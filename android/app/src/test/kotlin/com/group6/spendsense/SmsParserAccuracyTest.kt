package com.group6.spendsense

import com.group6.spendsense.domain.classifier.HybridExpenseClassifier
import com.group6.spendsense.domain.model.TransactionType
import com.group6.spendsense.telephony.SmsParseOutcome
import com.group6.spendsense.telephony.SmsRegexParser
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.abs

/**
 * Automated JUnit evaluation suite corresponding to SpendSense Proposal Part 5A:
 * - Metric 1: SMS Ingestion and Extraction Accuracy across 60+ varied Philippine SMS formats
 *   (GCash, Maya, GrabPay, and local commercial/digital banks). Success Target: > 94% precision & recall.
 * - Metric 2: Local regex parsing + categorization latency across 20+ consecutive trials (< 50 ms target).
 */
class SmsParserAccuracyTest {

    private val parser = SmsRegexParser(HybridExpenseClassifier())

    private data class PositiveSmsCase(
        val sender: String,
        val body: String,
        val expectedProvider: String,
        val expectedAmount: Double,
        val expectedType: TransactionType,
        val expectedMerchantContains: String
    )

    private data class NegativeSmsCase(
        val sender: String,
        val body: String
    )

    private val positiveTestBank: List<PositiveSmsCase> = listOf(
        // --- GCash (15 formats) ---
        PositiveSmsCase(
            "GCash",
            "You have sent PHP 150.00 of GCash to JUAN DELA CRUZ (09171234567) on 2026-11-30 12:30 PM. Your new balance is PHP 1,850.00. Ref. No. 1023456789012.",
            "GCASH", 150.00, TransactionType.OUTFLOW, "JUAN DELA CRUZ"
        ),
        PositiveSmsCase(
            "GCash",
            "You have paid PHP 245.50 to JOLLIBEE ALANGILAN via GCash on 11/30/2026 01:15 PM. Ref. No. 9012345678901. New Balance: PHP 1,604.50.",
            "GCASH", 245.50, TransactionType.OUTFLOW, "JOLLIBEE ALANGILAN"
        ),
        PositiveSmsCase(
            "GCash",
            "Your payment of Php 899.00 to PLDT HOME via GCash has been processed. Ref No. 881234567890. Balance: Php 705.50.",
            "GCASH", 899.00, TransactionType.OUTFLOW, "PLDT HOME"
        ),
        PositiveSmsCase(
            "GCash",
            "You have bought Load worth PHP 50.00 for 09171234567. Ref. No. 771234567890. Your new balance is PHP 655.50.",
            "GCASH", 50.00, TransactionType.OUTFLOW, "Prepaid Load"
        ),
        PositiveSmsCase(
            "GCash",
            "You have received PHP 2,000.00 of GCash from MARIA CLARA (09189876543). Your new balance is PHP 2,655.50. Ref. No. 661234567890.",
            "GCASH", 2000.00, TransactionType.INFLOW, "MARIA CLARA"
        ),
        PositiveSmsCase(
            "GCash",
            "You have cashed in PHP 1,500.00 via 7-Eleven. Your new balance is PHP 4,155.50. Ref. No. 551234567890.",
            "GCASH", 1500.00, TransactionType.INFLOW, "7-Eleven"
        ),
        PositiveSmsCase(
            "GCash",
            "You have transferred PHP 500.00 to BDO Account ending in 1234. Ref. No. 441234567890. New balance is PHP 3,655.50.",
            "GCASH", 500.00, TransactionType.OUTFLOW, "BDO Account"
        ),
        PositiveSmsCase(
            "GCASH",
            "You have paid PHP 85.00 to CAMPUS CANTEEN BSU via GCash QR on 2026-11-30. Ref. No. 331234567891.",
            "GCASH", 85.00, TransactionType.OUTFLOW, "CAMPUS CANTEEN BSU"
        ),
        PositiveSmsCase(
            "GCash",
            "You have paid ₱129.00 to CHOWKING BATANGAS on 11/30/2026. Ref. No. 331234567892. Balance: ₱3,441.50.",
            "GCASH", 129.00, TransactionType.OUTFLOW, "CHOWKING BATANGAS"
        ),
        PositiveSmsCase(
            "2882",
            "GCash: You have paid PHP 175.00 to NATIONAL BOOK STORE via GCash on 2026-11-30. Ref. No. 331234567893.",
            "GCASH", 175.00, TransactionType.OUTFLOW, "NATIONAL BOOK STORE"
        ),
        PositiveSmsCase(
            "GCash",
            "You have paid PHP 299.00 to SPOTIFY PH via GCash Auto-Debit on 11/30/2026. Ref No. 331234567894.",
            "GCASH", 299.00, TransactionType.OUTFLOW, "SPOTIFY PH"
        ),
        PositiveSmsCase(
            "GCash",
            "You have received PHP 350.00 of GCash from JOSE RIZAL (09191112233). New balance is PHP 3,267.50. Ref. No. 331234567895.",
            "GCASH", 350.00, TransactionType.INFLOW, "JOSE RIZAL"
        ),
        PositiveSmsCase(
            "GCash",
            "You have paid PHP 410.25 to MERCURY DRUG ALANGILAN via GCash. Ref. No. 331234567896. New Balance: PHP 2,857.25.",
            "GCASH", 410.25, TransactionType.OUTFLOW, "MERCURY DRUG ALANGILAN"
        ),
        PositiveSmsCase(
            "GCash",
            "You have bought Load worth PHP 99.00 for 09271234567. Ref. No. 331234567897.",
            "GCASH", 99.00, TransactionType.OUTFLOW, "Prepaid Load"
        ),
        PositiveSmsCase(
            "GCash",
            "Your payment of PHP 1,250.00 to CONVERGE ICT via GCash was successful. Ref. No. 331234567898.",
            "GCASH", 1250.00, TransactionType.OUTFLOW, "CONVERGE ICT"
        ),

        // --- Maya (12 formats) ---
        PositiveSmsCase(
            "Maya",
            "You paid PHP 185.00 to STARBUCKS BATANGAS using Maya on 30 Nov 2026. Ref No: MYA20261130001. Available Balance: PHP 1,215.00.",
            "MAYA", 185.00, TransactionType.OUTFLOW, "STARBUCKS BATANGAS"
        ),
        PositiveSmsCase(
            "Maya",
            "Your Maya Visa card ending in 4321 was charged PHP 399.00 at NATIONAL BOOK STORE on 2026-11-30. Ref: 9988776655.",
            "MAYA", 399.00, TransactionType.OUTFLOW, "NATIONAL BOOK STORE"
        ),
        PositiveSmsCase(
            "Maya",
            "You sent P 300.00 to PEDRO SANTOS via Maya. Reference No. 112233445566. New Balance: P 915.00.",
            "MAYA", 300.00, TransactionType.OUTFLOW, "PEDRO SANTOS"
        ),
        PositiveSmsCase(
            "Maya",
            "You received PHP 1,000.00 from ANA REYES in your Maya account. Ref No. 223344556677. New Balance: PHP 1,915.00.",
            "MAYA", 1000.00, TransactionType.INFLOW, "ANA REYES"
        ),
        PositiveSmsCase(
            "Maya",
            "You added PHP 500.00 to your Maya Wallet via Instapay. Ref: 334455667788.",
            "MAYA", 500.00, TransactionType.INFLOW, "Instapay"
        ),
        PositiveSmsCase(
            "Maya",
            "Your Maya bills payment of Php 650.00 to MERALCO was successful. Ref No: 445566778899.",
            "MAYA", 650.00, TransactionType.OUTFLOW, "MERALCO"
        ),
        PositiveSmsCase(
            "PayMaya",
            "You paid P 220.00 to MR. DIY BATANGAS using Maya on 30 Nov 2026. Ref No: MYA2026113009.",
            "MAYA", 220.00, TransactionType.OUTFLOW, "MR. DIY BATANGAS"
        ),
        PositiveSmsCase(
            "Maya",
            "You paid PHP 115.00 to DUNKIN DONUTS SM BATANGAS using Maya QR. Ref No: MYA2026113010.",
            "MAYA", 115.00, TransactionType.OUTFLOW, "DUNKIN DONUTS"
        ),
        PositiveSmsCase(
            "Maya",
            "Your Maya card ending in 4321 was charged PHP 549.00 at NETFLIX PH on 2026-11-30. Ref: MYA2026113011.",
            "MAYA", 549.00, TransactionType.OUTFLOW, "NETFLIX PH"
        ),
        PositiveSmsCase(
            "Maya",
            "Cashback of PHP 50.00 has been credited to your Maya account from MAYA REWARDS. Ref: CB123456.",
            "MAYA", 50.00, TransactionType.INFLOW, "MAYA REWARDS"
        ),
        PositiveSmsCase(
            "2256",
            "Maya: You paid PHP 75.00 to ALFAMART ALANGILAN on 11/30/2026. Ref: MYA2026113012.",
            "MAYA", 75.00, TransactionType.OUTFLOW, "ALFAMART ALANGILAN"
        ),
        PositiveSmsCase(
            "Maya",
            "You transferred PHP 800.00 to BPI Account 9012 via Maya. Ref: MYA2026113013. Available Balance: PHP 1,100.00.",
            "MAYA", 800.00, TransactionType.OUTFLOW, "BPI Account 9012"
        ),

        // --- GrabPay & ShopeePay (8 formats) ---
        PositiveSmsCase(
            "GrabPay",
            "GrabPay: You paid PHP 142.00 to GrabFood - McDonald's on 30/11/2026. Ref: GP-88442211.",
            "GRABPAY", 142.00, TransactionType.OUTFLOW, "GrabFood - McDonald's"
        ),
        PositiveSmsCase(
            "GrabPay",
            "GrabPay: You topped up PHP 500.00 via BPI Online. New balance: PHP 642.00. Ref: GP-88442212.",
            "GRABPAY", 500.00, TransactionType.INFLOW, "BPI Online"
        ),
        PositiveSmsCase(
            "GrabPay",
            "GrabPay: PHP 142.00 has been refunded from GrabCar to your GrabPay Wallet. Ref: GP-88442213.",
            "GRABPAY", 142.00, TransactionType.INFLOW, "GrabCar"
        ),
        PositiveSmsCase(
            "Grab",
            "GrabPay: You paid PHP 189.00 to GrabCar on 30/11/2026. Ref: GP-88442214. New balance: PHP 453.00.",
            "GRABPAY", 189.00, TransactionType.OUTFLOW, "GrabCar"
        ),
        PositiveSmsCase(
            "GrabPay",
            "GrabPay: You paid PHP 260.00 to GrabFood - Mang Inasal on 30/11/2026. Ref: GP-88442215.",
            "GRABPAY", 260.00, TransactionType.OUTFLOW, "GrabFood - Mang Inasal"
        ),
        PositiveSmsCase(
            "GrabPay",
            "GrabPay: You paid PHP 95.00 to 7-ELEVEN BATANGAS on 30/11/2026. Ref: GP-88442216.",
            "GRABPAY", 95.00, TransactionType.OUTFLOW, "7-ELEVEN BATANGAS"
        ),
        PositiveSmsCase(
            "ShopeePay",
            "ShopeePay: You paid PHP 349.00 to SHOPEE CHECKOUT on 2026-11-30. Ref No. SP11223344.",
            "SHOPEEPAY", 349.00, TransactionType.OUTFLOW, "SHOPEE CHECKOUT"
        ),
        PositiveSmsCase(
            "ShopeePay",
            "ShopeePay: You cashed in PHP 1,000.00 via SeaBank. Ref No. SP11223345. Balance: PHP 1,349.00.",
            "SHOPEEPAY", 1000.00, TransactionType.INFLOW, "SeaBank"
        ),

        // --- Philippine Commercial & Digital Banks (20 formats) ---
        PositiveSmsCase(
            "BDO Alert",
            "BDO Alert: PHP 450.00 was debited from your acct ending 5678 for POS Purchase at WATSONS SM BATANGAS on 11/30/26. Ref: BDO112233.",
            "BDO", 450.00, TransactionType.OUTFLOW, "WATSONS SM BATANGAS"
        ),
        PositiveSmsCase(
            "BDO",
            "BDO Alert: You received PHP 3,500.00 via InstaPay from JUAN DELA CRUZ. Ref No. IP99001122.",
            "BDO", 3500.00, TransactionType.INFLOW, "JUAN DELA CRUZ"
        ),
        PositiveSmsCase(
            "BDO Unibank",
            "BDO Alert: Withdrawal of PHP 2,000.00 at ATM SM CITY BATANGAS on 11/30/2026. Avail Bal: PHP 6,500.00. Ref: BDO998811.",
            "BDO", 2000.00, TransactionType.OUTFLOW, "ATM SM CITY BATANGAS"
        ),
        PositiveSmsCase(
            "BPI",
            "BPI: Your account ending 9012 was debited PHP 1,200.00 for transfer to MERCURY DRUG. Ref: BPI778899.",
            "BPI", 1200.00, TransactionType.OUTFLOW, "MERCURY DRUG"
        ),
        PositiveSmsCase(
            "BPI",
            "BPI: PHP 5,000.00 has been credited to your account ending 9012 from SCHOLARSHIP ALLOWANCE. Ref: BPI778900.",
            "BPI", 5000.00, TransactionType.INFLOW, "SCHOLARSHIP ALLOWANCE"
        ),
        PositiveSmsCase(
            "BPI Alert",
            "BPI: PHP 320.00 was deducted from your account for GRABFOOD ORDER on 11/30/2026. Ref: BPI991122.",
            "BPI", 320.00, TransactionType.OUTFLOW, "GRABFOOD ORDER"
        ),
        PositiveSmsCase(
            "UnionBank",
            "UnionBank: PHP 275.00 spent at ANGKAS using card ending 1122 on 30Nov2026. Ref: UB554433.",
            "UNIONBANK", 275.00, TransactionType.OUTFLOW, "ANGKAS"
        ),
        PositiveSmsCase(
            "UBP",
            "UnionBank: You received PHP 2,500.00 from DAD ALLOWANCE via InstaPay. Ref: UB554434.",
            "UNIONBANK", 2500.00, TransactionType.INFLOW, "DAD ALLOWANCE"
        ),
        PositiveSmsCase(
            "UnionBank",
            "UnionBank: PHP 499.00 spent at FULLY BOOKED using card ending 1122 on 30Nov2026. Ref: UB554435.",
            "UNIONBANK", 499.00, TransactionType.OUTFLOW, "FULLY BOOKED"
        ),
        PositiveSmsCase(
            "Metrobank",
            "Metrobank: A purchase of PHP 620.00 at UNIQLO SM CITY was charged to your card ending 3344. Trace No. MB123456.",
            "METROBANK", 620.00, TransactionType.OUTFLOW, "UNIQLO SM CITY"
        ),
        PositiveSmsCase(
            "Metrobank",
            "Metrobank: Your payment of PHP 1,800.00 to BATSTATEU REGISTRAR was processed. Ref: MB123457.",
            "METROBANK", 1800.00, TransactionType.OUTFLOW, "BATSTATEU REGISTRAR"
        ),
        PositiveSmsCase(
            "LANDBANK",
            "LANDBANK: Withdrawal of PHP 1,000.00 at ATM BATSTATEU ALANGILAN on 11/30/2026. Avail Bal: PHP 4,200.00. Ref: LB445566.",
            "LANDBANK", 1000.00, TransactionType.OUTFLOW, "ATM BATSTATEU ALANGILAN"
        ),
        PositiveSmsCase(
            "LandBank",
            "LANDBANK: PHP 4,500.00 has been credited to your account from CHED SCHOLARSHIP STIPEND. Ref: LB445567.",
            "LANDBANK", 4500.00, TransactionType.INFLOW, "CHED SCHOLARSHIP STIPEND"
        ),
        PositiveSmsCase(
            "GoTyme",
            "GoTyme Bank: You paid PHP 89.00 at ROBINSONS SUPERMARKET using your GoTyme Visa card. Bal: PHP 911.00. Ref: GT112233.",
            "GOTYME", 89.00, TransactionType.OUTFLOW, "ROBINSONS SUPERMARKET"
        ),
        PositiveSmsCase(
            "GoTymeBank",
            "GoTyme Bank: You received PHP 1,200.00 from MAMA BAON via InstaPay. Bal: PHP 2,111.00. Ref: GT112234.",
            "GOTYME", 1200.00, TransactionType.INFLOW, "MAMA BAON"
        ),
        PositiveSmsCase(
            "SeaBank",
            "SeaBank: You transferred PHP 250.00 to SHOPEE PAY via InstaPay. Ref No. SB998877.",
            "SEABANK", 250.00, TransactionType.OUTFLOW, "SHOPEE PAY"
        ),
        PositiveSmsCase(
            "SeaBank",
            "SeaBank: You received PHP 1,500.00 from MOM ALLOWANCE via InstaPay. Ref No. SB998878.",
            "SEABANK", 1500.00, TransactionType.INFLOW, "MOM ALLOWANCE"
        ),
        PositiveSmsCase(
            "RCBC",
            "RCBC: Your card ending 7788 was charged PHP 380.00 at SM CINEMA BATANGAS on 11/30/2026. Ref: RC102030.",
            "RCBC", 380.00, TransactionType.OUTFLOW, "SM CINEMA BATANGAS"
        ),
        PositiveSmsCase(
            "SecurityBank",
            "Security Bank: You have a debit of PHP 750.00 at PETRON ALANGILAN on 2026-11-30. Ref: SBC441122.",
            "SECURITYBANK", 750.00, TransactionType.OUTFLOW, "PETRON ALANGILAN"
        ),
        PositiveSmsCase(
            "PNB",
            "PNB Alert: PHP 310.00 was debited from your account for POS Purchase at KFC BATANGAS on 11/30/2026. Ref: PNB556677.",
            "PNB", 310.00, TransactionType.OUTFLOW, "KFC BATANGAS"
        )
    )

    private val negativeTestBank: List<NegativeSmsCase> = listOf(
        NegativeSmsCase("GCash", "Your GCash OTP is 123456. Never share this code with anyone."),
        NegativeSmsCase("Maya", "Your One-Time PIN is 654321. Do not share this OTP with anyone."),
        NegativeSmsCase("GCash", "GCash: Get up to PHP 500 cashback when you pay bills this week! Tap here."),
        NegativeSmsCase("Maya", "Maya: New login detected on your device. If this wasn't you, contact support."),
        NegativeSmsCase("BDO", "BDO: Your available balance is PHP 2,500.00."),
        NegativeSmsCase("BPI", "BPI Reminder: Your credit card payment of PHP 1,500.00 is due on Dec 15, 2026."),
        NegativeSmsCase("UnionBank", "UnionBank: Enjoy up to PHP 1,000 off with our exclusive offer! Use code UBP1000."),
        NegativeSmsCase("09171234567", "Hey! I sent you PHP 200.00 earlier, let me know if you got it."),
        NegativeSmsCase("Metrobank", "Metrobank: Your verification code is 998877 to reset your password."),
        NegativeSmsCase("GrabPay", "Grab: Win up to PHP 10,000 this holiday season! Claim your voucher now.")
    )

    @Test
    fun evaluate65SmsTestBank_exceeds94PercentPrecisionAndRecall() {
        var truePositives = 0
        var falseNegatives = 0
        var falsePositives = 0
        var trueNegatives = 0
        val failures = mutableListOf<String>()

        for ((index, tc) in positiveTestBank.withIndex()) {
            val outcome = parser.parse(tc.sender, tc.body)
            if (outcome is SmsParseOutcome.Success) {
                val p = outcome.parsed
                val amountOk = abs(p.amount - tc.expectedAmount) < 0.01
                val providerOk = p.normalizedProvider == tc.expectedProvider
                val typeOk = p.type == tc.expectedType
                val merchantOk = p.merchant.contains(tc.expectedMerchantContains, ignoreCase = true)

                if (amountOk && providerOk && typeOk && merchantOk) {
                    truePositives++
                } else {
                    falseNegatives++
                    failures.add(
                        "Case #${index + 1} mismatch: expected=(${tc.expectedProvider}, ${tc.expectedAmount}, ${tc.expectedType}, '${tc.expectedMerchantContains}') " +
                            "actual=(${p.normalizedProvider}, ${p.amount}, ${p.type}, '${p.merchant}')"
                    )
                }
            } else {
                falseNegatives++
                val reason = (outcome as SmsParseOutcome.Ignored).reason
                failures.add("Case #${index + 1} unexpectedly ignored ($reason): ${tc.body}")
            }
        }

        for ((index, neg) in negativeTestBank.withIndex()) {
            val outcome = parser.parse(neg.sender, neg.body)
            if (outcome is SmsParseOutcome.Ignored) {
                trueNegatives++
            } else {
                falsePositives++
                failures.add("Negative #${index + 1} falsely accepted: ${neg.body}")
            }
        }

        val total = positiveTestBank.size + negativeTestBank.size
        val precision = if (truePositives + falsePositives > 0) {
            truePositives.toDouble() / (truePositives + falsePositives)
        } else 0.0
        val recall = if (truePositives + falseNegatives > 0) {
            truePositives.toDouble() / (truePositives + falseNegatives)
        } else 0.0
        val accuracy = (truePositives + trueNegatives).toDouble() / total

        assertTrue(
            "Test bank must contain at least 60 SMS samples (actual: $total)",
            total >= 60
        )
        assertTrue(
            "Precision (${"%.2f".format(precision * 100)}%) must exceed 94%. Failures:\n${failures.joinToString("\n")}",
            precision > 0.94
        )
        assertTrue(
            "Recall (${"%.2f".format(recall * 100)}%) must exceed 94%. Failures:\n${failures.joinToString("\n")}",
            recall > 0.94
        )
        assertTrue(
            "Overall Accuracy (${"%.2f".format(accuracy * 100)}%) must exceed 94%. Failures:\n${failures.joinToString("\n")}",
            accuracy > 0.94
        )
    }

    @Test
    fun parsingAndClassificationLatency_isWellUnder50msAcross20Trials() {
        // Warmup JIT
        repeat(5) {
            parser.parse(positiveTestBank[0].sender, positiveTestBank[0].body)
        }

        val durationsMs = mutableListOf<Double>()
        for (i in 0 until 20) {
            val sample = positiveTestBank[i % positiveTestBank.size]
            val start = System.nanoTime()
            val outcome = parser.parse(sample.sender, sample.body)
            val elapsedMs = (System.nanoTime() - start) / 1_000_000.0
            assertTrue(outcome is SmsParseOutcome.Success)
            durationsMs.add(elapsedMs)
        }

        val avgMs = durationsMs.average()
        assertTrue(
            "Average parsing + classification latency (${"%.3f".format(avgMs)} ms) exceeded 50 ms target",
            avgMs < 50.0
        )
    }
}
