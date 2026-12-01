package com.group6.spendsense.telephony

import java.util.Locale

/**
 * Authenticates alphanumeric GSM SMS sender IDs and maps them to normalized financial providers
 * and default wallet routing tags (GCash, Maya, GrabPay, and local Philippine commercial banks).
 */
object SmsSenderRegistry {

    data class RecognizedSender(
        val providerCode: String,
        val displayName: String,
        val defaultWalletTag: String,
        val isBank: Boolean
    )

    private data class ProviderDescriptor(
        val providerCode: String,
        val displayName: String,
        val defaultWalletTag: String,
        val isBank: Boolean,
        val senderAliases: List<String>,
        val bodyAnchors: List<String>
    )

    private val providers = listOf(
        ProviderDescriptor(
            providerCode = "GCASH",
            displayName = "GCash",
            defaultWalletTag = "GCASH",
            isBank = false,
            senderAliases = listOf("gcash", "g-cash", "mynt", "2882"),
            bodyAnchors = listOf("gcash", "express send")
        ),
        ProviderDescriptor(
            providerCode = "MAYA",
            displayName = "Maya",
            defaultWalletTag = "MAYA",
            isBank = false,
            senderAliases = listOf("maya", "paymaya", "mayabank", "maya bank", "2256"),
            bodyAnchors = listOf("maya", "paymaya")
        ),
        ProviderDescriptor(
            providerCode = "GRABPAY",
            displayName = "GrabPay",
            defaultWalletTag = "GRABPAY",
            isBank = false,
            senderAliases = listOf("grabpay", "grab", "grabph"),
            bodyAnchors = listOf("grabpay", "grabfood", "grabcar")
        ),
        ProviderDescriptor(
            providerCode = "SHOPEEPAY",
            displayName = "ShopeePay",
            defaultWalletTag = "GCASH",
            isBank = false,
            senderAliases = listOf("shopeepay", "shopee"),
            bodyAnchors = listOf("shopeepay")
        ),
        ProviderDescriptor(
            providerCode = "BDO",
            displayName = "BDO",
            defaultWalletTag = "BANK",
            isBank = true,
            senderAliases = listOf("bdo", "bdo alert", "bdo unibank", "bdounibank", "bdo online", "225678"),
            bodyAnchors = listOf("bdo alert", "bdo unibank", "bdo account", "bdo online", "bdo:")
        ),
        ProviderDescriptor(
            providerCode = "BPI",
            displayName = "BPI",
            defaultWalletTag = "BANK",
            isBank = true,
            senderAliases = listOf("bpi", "bpi alert", "bpionline", "bpi bank"),
            bodyAnchors = listOf("bpi:", "bpi alert", "bpi account", "bpi online", "bpi debit")
        ),
        ProviderDescriptor(
            providerCode = "UNIONBANK",
            displayName = "UnionBank",
            defaultWalletTag = "BANK",
            isBank = true,
            senderAliases = listOf("unionbank", "ubp", "ub online", "unionbankph"),
            bodyAnchors = listOf("unionbank", "ubp")
        ),
        ProviderDescriptor(
            providerCode = "METROBANK",
            displayName = "Metrobank",
            defaultWalletTag = "BANK",
            isBank = true,
            senderAliases = listOf("metrobank", "mbtc", "metrobank card"),
            bodyAnchors = listOf("metrobank", "mbtc")
        ),
        ProviderDescriptor(
            providerCode = "LANDBANK",
            displayName = "LandBank",
            defaultWalletTag = "BANK",
            isBank = true,
            senderAliases = listOf("landbank", "lbp", "landbankph"),
            bodyAnchors = listOf("landbank", "iaccess")
        ),
        ProviderDescriptor(
            providerCode = "GOTYME",
            displayName = "GoTyme Bank",
            defaultWalletTag = "BANK",
            isBank = true,
            senderAliases = listOf("gotyme", "gotymebank", "gotyme bank"),
            bodyAnchors = listOf("gotyme")
        ),
        ProviderDescriptor(
            providerCode = "SEABANK",
            displayName = "SeaBank",
            defaultWalletTag = "BANK",
            isBank = true,
            senderAliases = listOf("seabank", "seabankph", "seabank ph"),
            bodyAnchors = listOf("seabank")
        ),
        ProviderDescriptor(
            providerCode = "RCBC",
            displayName = "RCBC",
            defaultWalletTag = "BANK",
            isBank = true,
            senderAliases = listOf("rcbc", "rcbc bankard", "rcbc pulz"),
            bodyAnchors = listOf("rcbc")
        ),
        ProviderDescriptor(
            providerCode = "SECURITYBANK",
            displayName = "Security Bank",
            defaultWalletTag = "BANK",
            isBank = true,
            senderAliases = listOf("securitybank", "security bank", "sbc", "sb alert"),
            bodyAnchors = listOf("security bank")
        ),
        ProviderDescriptor(
            providerCode = "PNB",
            displayName = "PNB",
            defaultWalletTag = "BANK",
            isBank = true,
            senderAliases = listOf("pnb", "pnb alert", "pnb digital"),
            bodyAnchors = listOf("pnb:", "pnb alert", "pnb account")
        ),
        ProviderDescriptor(
            providerCode = "CHINABANK",
            displayName = "Chinabank",
            defaultWalletTag = "BANK",
            isBank = true,
            senderAliases = listOf("chinabank", "cbc", "chinabank alert"),
            bodyAnchors = listOf("chinabank")
        )
    )

    private val shortCodePattern = Regex("^\\d{4,8}$")

    /**
     * Resolves a sender ID (and optionally message body when originating from a carrier short code)
     * into a [RecognizedSender], or returns null if the SMS is from an unrecognized personal number.
     */
    fun resolve(senderId: String, messageBody: String = ""): RecognizedSender? {
        val cleanSender = senderId.trim().lowercase(Locale.ROOT)
        if (cleanSender.isEmpty()) return null

        // 1. Direct alphanumeric sender authentication
        for (provider in providers) {
            if (provider.senderAliases.any { alias ->
                    cleanSender == alias ||
                        cleanSender.replace(" ", "") == alias.replace(" ", "") ||
                        (alias.length >= 3 && cleanSender.contains(alias))
                }
            ) {
                return provider.toRecognized()
            }
        }

        // 2. Numeric telecom short codes (e.g., 2882, 2255, 292906) verified against body provider anchor
        if (shortCodePattern.matches(cleanSender) && messageBody.isNotBlank()) {
            val cleanBody = messageBody.lowercase(Locale.ROOT)
            for (provider in providers) {
                if (provider.bodyAnchors.any { cleanBody.contains(it) }) {
                    return provider.toRecognized()
                }
            }
        }

        return null
    }

    private fun ProviderDescriptor.toRecognized(): RecognizedSender = RecognizedSender(
        providerCode = providerCode,
        displayName = displayName,
        defaultWalletTag = defaultWalletTag,
        isBank = isBank
    )
}
