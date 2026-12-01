package com.group6.spendsense.telephony

import com.group6.spendsense.domain.classifier.ExpenseClassifier
import com.group6.spendsense.domain.classifier.HybridExpenseClassifier
import com.group6.spendsense.domain.model.ParsedSmsTransaction
import com.group6.spendsense.domain.model.TransactionType
import java.util.Locale

sealed class SmsParseOutcome {
    data class Success(val parsed: ParsedSmsTransaction) : SmsParseOutcome()
    data class Ignored(val reason: String) : SmsParseOutcome()
}

/**
 * Resilient, token-agnostic Regex + Classification engine for Philippine e-wallets and banks.
 *
 * Designed per SpendSense Risk 1 Mitigation:
 * - Anchors on relative currency symbols ("PHP", "Php", "₱", "P") and action keywords rather than
 *   fragile fixed character positions.
 * - Filters out non-transaction noise (OTPs, login alerts, promos, standalone balance inquiries)
 *   to keep precision > 94%.
 * - Flags partial/ambiguous extractions with `needsReview = true` for one-tap UI review.
 */
class SmsRegexParser(
    private val classifier: ExpenseClassifier = HybridExpenseClassifier()
) {
    fun parse(
        senderId: String,
        rawMessage: String,
        timestamp: Long = System.currentTimeMillis(),
        simSubscriptionId: Int = -1
    ): SmsParseOutcome {
        val parseStartNanos = System.nanoTime()
        val message = rawMessage.replace(Regex("\\s+"), " ").trim()
        if (message.isEmpty()) {
            return SmsParseOutcome.Ignored("Empty SMS body")
        }

        // 1. Sender authentication
        val recognizedSender = SmsSenderRegistry.resolve(senderId, message)
            ?: return SmsParseOutcome.Ignored("Unrecognized financial sender: $senderId")

        // 2. Non-transaction noise filter (OTPs, promos, login alerts, reminders)
        val nonTxReason = detectNonTransactionNoise(message)
        if (nonTxReason != null) {
            return SmsParseOutcome.Ignored(nonTxReason)
        }

        // 3. Extract remaining balance first so we never mistake balance for transaction amount
        val balanceMatch = extractBalance(message)
        val messageWithoutBalance = if (balanceMatch != null) {
            message.removeRange(balanceMatch.range).replace(Regex("\\s+"), " ").trim()
        } else {
            message
        }

        // 4. Determine transaction direction (INFLOW vs OUTFLOW)
        val direction = detectTransactionType(messageWithoutBalance)
            ?: return SmsParseOutcome.Ignored("No valid financial inflow/outflow action detected")

        // 5. Extract transaction amount using currency-anchored regex
        val amount = extractAmount(messageWithoutBalance)
            ?: return SmsParseOutcome.Ignored("No valid PHP transaction amount found")

        if (amount <= 0.0) {
            return SmsParseOutcome.Ignored("Non-positive transaction amount")
        }

        // 6. Extract reference ID (optional but increases confidence & powers deduplication)
        val referenceId = extractReferenceId(message)

        // 7. Extract merchant / counterparty
        val extractedMerchant = extractMerchant(
            message = messageWithoutBalance,
            providerName = recognizedSender.displayName,
            type = direction
        )

        val missingFields = mutableListOf<String>()
        val finalMerchant = if (extractedMerchant != null && extractedMerchant.length >= 2) {
            extractedMerchant
        } else {
            missingFields.add("merchant")
            "${recognizedSender.displayName} ${if (direction == TransactionType.INFLOW) "Inflow" else "Transaction"}"
        }

        if (referenceId == null) {
            missingFields.add("referenceId")
        }

        val parsingDurationMs = (System.nanoTime() - parseStartNanos) / 1_000_000.0

        // 8. On-device categorization
        val classification = classifier.classify(
            merchant = finalMerchant,
            rawMessage = message,
            type = direction
        )

        val confidence = computeConfidence(
            hasMerchant = extractedMerchant != null,
            hasReference = referenceId != null,
            classifierConfidence = classification.confidence
        )

        val needsReview = extractedMerchant == null || confidence < REVIEW_CONFIDENCE_THRESHOLD

        return SmsParseOutcome.Success(
            ParsedSmsTransaction(
                senderId = senderId.trim(),
                normalizedProvider = recognizedSender.providerCode,
                amount = amount,
                currency = "PHP",
                type = direction,
                merchant = finalMerchant,
                referenceId = referenceId,
                remainingBalance = balanceMatch?.amount,
                category = classification.category,
                confidence = confidence,
                needsReview = needsReview,
                missingFields = missingFields,
                parsingDurationMs = parsingDurationMs,
                classificationDurationMs = classification.durationMs,
                rawMessage = rawMessage,
                timestamp = timestamp,
                simSubscriptionId = simSubscriptionId
            )
        )
    }

    private fun detectNonTransactionNoise(message: String): String? {
        val lower = message.lowercase(Locale.ROOT)
        if (OTP_PATTERN.containsMatchIn(lower)) {
            return "OTP or verification code message"
        }
        if (SECURITY_ALERT_PATTERN.containsMatchIn(lower)) {
            return "Account security/login alert"
        }
        if (PROMO_PATTERN.containsMatchIn(lower)) {
            return "Promotional or marketing message"
        }
        if (REMINDER_PATTERN.containsMatchIn(lower) && !ACTION_COMPLETION_PATTERN.containsMatchIn(lower)) {
            return "Payment reminder or due notice"
        }
        return null
    }

    private data class BalanceExtraction(val amount: Double, val range: IntRange)

    private fun extractBalance(message: String): BalanceExtraction? {
        val match = BALANCE_CLAUSE_PATTERN.find(message) ?: return null
        val numericStr = match.groupValues.getOrNull(1)?.replace(",", "") ?: return null
        val value = numericStr.toDoubleOrNull() ?: return null
        return BalanceExtraction(amount = value, range = match.range)
    }

    private fun detectTransactionType(messageWithoutBalance: String): TransactionType? {
        val lower = messageWithoutBalance.lowercase(Locale.ROOT)

        // Check explicit inflow verbs first (including refunds & credits that may mention "purchase")
        if (INFLOW_STRONG_PATTERN.containsMatchIn(lower)) {
            return TransactionType.INFLOW
        }

        // Check outflow verbs
        if (OUTFLOW_PATTERN.containsMatchIn(lower)) {
            return TransactionType.OUTFLOW
        }

        // Secondary inflow verbs (e.g., "added PHP 500 to your wallet", "deposit of PHP 1000")
        if (INFLOW_SECONDARY_PATTERN.containsMatchIn(lower)) {
            return TransactionType.INFLOW
        }

        return null
    }

    private fun extractAmount(messageWithoutBalance: String): Double? {
        val primaryMatch = CURRENCY_BEFORE_AMOUNT_PATTERN.find(messageWithoutBalance)
        if (primaryMatch != null) {
            val cleaned = primaryMatch.groupValues[1].replace(",", "")
            cleaned.toDoubleOrNull()?.let { return it }
        }

        val secondaryMatch = AMOUNT_BEFORE_CURRENCY_PATTERN.find(messageWithoutBalance)
        if (secondaryMatch != null) {
            val cleaned = secondaryMatch.groupValues[1].replace(",", "")
            cleaned.toDoubleOrNull()?.let { return it }
        }

        return null
    }

    private fun extractReferenceId(message: String): String? {
        val match = REFERENCE_ID_PATTERN.find(message) ?: return null
        return match.groupValues[1].trimEnd('.', ',', ';', ')')
    }

    private fun extractMerchant(
        message: String,
        providerName: String,
        type: TransactionType
    ): String? {
        // Special-case: Prepaid load purchases (e.g., "bought Load worth PHP 50.00 for 09171234567")
        val loadMatch = LOAD_PURCHASE_PATTERN.find(message)
        if (loadMatch != null) {
            val recipient = loadMatch.groupValues.getOrNull(1)?.trim().orEmpty()
            return if (recipient.isNotEmpty()) "Prepaid Load ($recipient)" else "Prepaid Load"
        }

        // Special-case: ATM withdrawal ("Withdrawal of PHP 1,000.00 at ATM BATSTATEU")
        val atmMatch = ATM_PATTERN.find(message)
        if (atmMatch != null) {
            val loc = cleanMerchantName(atmMatch.groupValues[1])
            if (loc.isNotEmpty()) return "ATM $loc".replace(Regex("^ATM\\s+ATM\\s+", RegexOption.IGNORE_CASE), "ATM ")
        }

        val orderedPatterns = if (type == TransactionType.INFLOW) {
            INFLOW_MERCHANT_PATTERNS
        } else {
            OUTFLOW_MERCHANT_PATTERNS
        }

        for (pattern in orderedPatterns) {
            val match = pattern.find(message)
            if (match != null) {
                val candidate = cleanMerchantName(match.groupValues[1])
                if (isValidMerchantCandidate(candidate, providerName)) {
                    return candidate
                }
            }
        }

        return null
    }

    private fun cleanMerchantName(raw: String): String {
        var cleaned = raw.trim()

        // Truncate at known trailing delimiters (dates, references, channels, account details)
        val stopPatterns = listOf(
            Regex("\\s+on\\s+\\d{1,4}[/-].*$", RegexOption.IGNORE_CASE),
            Regex("\\s+on\\s+(?:jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec|\\d{1,2}\\s*(?:jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)).*$", RegexOption.IGNORE_CASE),
            Regex("\\s+using\\s+.*$", RegexOption.IGNORE_CASE),
            Regex("\\s+via\\s+.*$", RegexOption.IGNORE_CASE),
            Regex("\\s+with\\s+(?:ref|reference|trace|card|your).*$", RegexOption.IGNORE_CASE),
            Regex("\\s+in\\s+your\\s+.*$", RegexOption.IGNORE_CASE),
            Regex("\\s+to\\s+your\\s+.*$", RegexOption.IGNORE_CASE),
            Regex("\\s+from\\s+your\\s+.*$", RegexOption.IGNORE_CASE),
            Regex("\\s+was\\s+(?:successful|processed|completed|charged|debited|credited).*$", RegexOption.IGNORE_CASE),
            Regex("\\s+has\\s+been\\s+.*$", RegexOption.IGNORE_CASE),
            Regex("\\s+(?:ref\\.?\\s*no\\.?|reference|trace\\s*no\\.?|txn\\s*id).*$", RegexOption.IGNORE_CASE),
            Regex("\\s*\\(0?9\\d{9}\\).*$"),
            Regex("\\s*\\(\\+?63\\d{10}\\).*$")
        )

        for (stop in stopPatterns) {
            cleaned = cleaned.replace(stop, "")
        }

        cleaned = cleaned
            .trim()
            .trimEnd('.', ',', ';', ':', '-', '!', ')')
            .trimStart(':', '-', '(')
            .replace(Regex("\\s+"), " ")
            .trim()

        return cleaned.take(64)
    }

    private fun isValidMerchantCandidate(candidate: String, providerName: String): Boolean {
        if (candidate.length < 2) return false
        val lower = candidate.lowercase(Locale.ROOT)
        if (lower in INVALID_MERCHANT_TOKENS) return false
        if (lower == providerName.lowercase(Locale.ROOT) || lower == "your ${providerName.lowercase(Locale.ROOT)} account") {
            return false
        }
        if (lower.startsWith("your ") && (lower.contains("account") || lower.contains("wallet") || lower.contains("card"))) {
            return false
        }
        return true
    }

    private fun computeConfidence(
        hasMerchant: Boolean,
        hasReference: Boolean,
        classifierConfidence: Double
    ): Double {
        var score = 0.55 // Verified sender + valid amount + valid direction
        if (hasMerchant) score += 0.22
        if (hasReference) score += 0.13
        score += (classifierConfidence * 0.10)
        return score.coerceIn(0.0, 0.99)
    }

    companion object {
        private const val REVIEW_CONFIDENCE_THRESHOLD = 0.72

        private val OTP_PATTERN = Regex(
            """\b(otp|one[\s-]?time[\s-]?(?:pin|password|code)|verification\s+code|authentication\s+code|mpin|never\s+share\s+this\s+code|do\s+not\s+share\s+(?:this|your)\s+(?:otp|code|pin))\b"""
        )

        private val SECURITY_ALERT_PATTERN = Regex(
            """\b(new\s+login|logged\s+in|sign[\s-]?in\s+detected|password\s+(?:changed|reset)|device\s+(?:linked|registered)|suspicious\s+login)\b"""
        )

        private val PROMO_PATTERN = Regex(
            """\b(get\s+up\s+to|win\s+up\s+to|cashback\s+when\s+you|tap\s+here|claim\s+your|exclusive\s+offer|apply\s+now|promo\s+runs|limited\s+time\s+offer|enjoy\s+up\s+to|use\s+code)\b"""
        )

        private val REMINDER_PATTERN = Regex(
            """\b(due\s+on|payment\s+due|reminder|statement\s+of\s+account|minimum\s+amount\s+due|please\s+pay\s+before)\b"""
        )

        private val ACTION_COMPLETION_PATTERN = Regex(
            """\b(paid|sent|received|debited|credited|charged|spent|withdrew|withdrawal|transferred|cashed\s+in|topped\s+up|refunded|processed|successful)\b"""
        )

        private val BALANCE_CLAUSE_PATTERN = Regex(
            """(?i)(?:your\s+)?(?:new|available|avail\.?|remaining|current|ending)?\s*(?:bal\.?|balance)\s*(?:is|:|of)?\s*(?:PHP|Php|PhP|₱|P(?=\s?\d))\s*([0-9]{1,3}(?:,[0-9]{3})*(?:\.[0-9]{1,2})?|[0-9]+(?:\.[0-9]{1,2})?)"""
        )

        private val CURRENCY_BEFORE_AMOUNT_PATTERN = Regex(
            """(?i)(?:PHP|Php|PhP|₱|\bP(?=\s?\d))\s*([0-9]{1,3}(?:,[0-9]{3})*(?:\.[0-9]{1,2})?|[0-9]+(?:\.[0-9]{1,2})?)"""
        )

        private val AMOUNT_BEFORE_CURRENCY_PATTERN = Regex(
            """(?i)\b([0-9]{1,3}(?:,[0-9]{3})*(?:\.[0-9]{1,2})?|[0-9]+(?:\.[0-9]{1,2})?)\s*(?:PHP|Php|PhP|pesos?)\b"""
        )

        private val INFLOW_STRONG_PATTERN = Regex(
            """\b(received|credited|credit\s+of|cashed\s+in|cash[\s-]?in\s+of|topped\s+up|refunded|refund\s+of|deposited|incoming\s+transfer)\b"""
        )

        private val INFLOW_SECONDARY_PATTERN = Regex(
            """\b(added\s+(?:php|p|₱).{0,30}\bto\s+your|deposit\s+of|cashback\s+of\s+(?:php|p|₱).{0,20}\bcredited)\b"""
        )

        private val OUTFLOW_PATTERN = Regex(
            """\b(paid|sent|debited|debit\s+of|charged|spent|purchased|purchase\s+of|pos\s+purchase|bought|withdrew|withdrawal|transferred|payment\s+of|bills\s+payment|deducted|auto[\s-]?debit|express\s+send|pay\s+qr)\b"""
        )

        private val REFERENCE_ID_PATTERN = Regex(
            """(?i)\b(?:ref\.?\s*no\.?|reference\s*(?:no\.?|number|id)?|ref\.?|trace\s*no\.?|txn\.?\s*(?:id|no\.?)|approval\s*code|confirmation\s*no\.?)\s*[:#]?\s*([A-Za-z0-9][A-Za-z0-9\-]{4,31})\b"""
        )

        private val LOAD_PURCHASE_PATTERN = Regex(
            """(?i)\b(?:bought|purchased)\s+(?:prepaid\s+)?load\b.*?(?:\bfor\s+([0-9+]{10,14}))?"""
        )

        private val ATM_PATTERN = Regex(
            """(?i)\b(?:withdrawal|withdrew)\b.*?\bat\s+(ATM[^.]+?)(?:\s+on\s+|\s+ref|\s+avail|$|\.)"""
        )

        private val OUTFLOW_MERCHANT_PATTERNS = listOf(
            // "for POS Purchase at WATSONS SM BATANGAS" / "purchase of PHP 620 at UNIQLO"
            Regex("""(?i)\b(?:pos\s+purchase|purchase|spent|charged|paid|withdrawal|withdrew)\b.*?\bat\s+(.+?)(?=(?<!\b(?:Mr|Ms|Dr|St|Jr|Sr|Co))\.\s|\.$|$)"""),
            // "for transfer to MERCURY DRUG" / "paid PHP 185 to STARBUCKS" / "sent PHP 150 of GCash to JUAN"
            Regex("""(?i)\b(?:paid|sent|transferred|payment\s+of|bills\s+payment|transfer)\b.*?\bto\s+(.+?)(?=(?<!\b(?:Mr|Ms|Dr|St|Jr|Sr|Co))\.\s|\.$|$)"""),
            // "charged to your card at ..." or general "at <MERCHANT>"
            Regex("""(?i)\bat\s+([A-Za-z0-9][A-Za-z0-9\s.&'/\-]{1,55})(?=\s+on\s+|\s+using\s+|\s+via\s+|\s+ref|\.\s|\.$|,|$)"""),
            // "to <MERCHANT>"
            Regex("""(?i)\bto\s+([A-Za-z0-9][A-Za-z0-9\s.&'/\-]{1,55})(?=\s+on\s+|\s+using\s+|\s+via\s+|\s+ref|\.\s|\.$|,|$)"""),
            // "for <PURPOSE>"
            Regex("""(?i)\bfor\s+([A-Za-z][A-Za-z0-9\s.&'/\-]{2,45})(?=\s+on\s+|\s+using\s+|\s+via\s+|\s+ref|\.\s|\.$|,|$)""")
        )

        private val INFLOW_MERCHANT_PATTERNS = listOf(
            // "received PHP 2,000 of GCash from MARIA CLARA" / "credited ... from SCHOLARSHIP ALLOWANCE"
            Regex("""(?i)\b(?:received|credited|refunded|refund)\b.*?\bfrom\s+(.+?)(?=(?<!\b(?:Mr|Ms|Dr|St|Jr|Sr|Co))\.\s|\.$|$)"""),
            // "cashed in PHP 1,500 via 7-Eleven" / "topped up PHP 500 via BPI Online"
            Regex("""(?i)\b(?:cashed\s+in|topped\s+up|added|deposited|cash[\s-]?in)\b.*?\bvia\s+(.+?)(?=(?<!\b(?:Mr|Ms|Dr|St|Jr|Sr|Co))\.\s|\.$|$)"""),
            // Fallback "from <SOURCE>"
            Regex("""(?i)\bfrom\s+([A-Za-z0-9][A-Za-z0-9\s.&'/\-]{1,55})(?=\s+on\s+|\s+via\s+|\s+in\s+your|\s+ref|\.\s|\.$|,|$)"""),
            // Fallback "via <CHANNEL>"
            Regex("""(?i)\bvia\s+([A-Za-z0-9][A-Za-z0-9\s.&'/\-]{1,45})(?=\s+on\s+|\s+ref|\.\s|\.$|,|$)""")
        )

        private val INVALID_MERCHANT_TOKENS = setOf(
            "your", "your account", "your wallet", "your card", "account", "wallet",
            "gcash", "maya", "grabpay", "bdo", "bpi", "online"
        )
    }
}
