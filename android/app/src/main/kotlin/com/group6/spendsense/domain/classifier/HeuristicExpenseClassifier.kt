package com.group6.spendsense.domain.classifier

import com.group6.spendsense.domain.model.ExpenseCategory
import com.group6.spendsense.domain.model.TransactionType
import java.util.Locale

/**
 * Deterministic, zero-latency (< 5 ms) on-device expense classifier tailored for Filipino
 * college students managing cash, e-wallets (GCash, Maya, GrabPay), and local bank accounts.
 *
 * Uses weighted merchant-priority token & phrase matching across Philippine student merchants,
 * campus expenses, utilities, and allowance patterns.
 */
class HeuristicExpenseClassifier : ExpenseClassifier {

    override val engineName: String = "On-Device Heuristic Lexicon Classifier"

    override fun classify(
        merchant: String,
        rawMessage: String,
        type: TransactionType
    ): ClassificationResult {
        val startNanos = System.nanoTime()

        val normMerchant = normalize(merchant)
        val normBody = normalize(rawMessage)

        if (type == TransactionType.INFLOW) {
            val category = classifyInflow(normMerchant, normBody)
            val elapsedMs = (System.nanoTime() - startNanos) / 1_000_000.0
            return ClassificationResult(
                category = category,
                confidence = if (category == ExpenseCategory.ALLOWANCE_INCOME) 0.90 else 0.86,
                durationMs = elapsedMs,
                engineName = engineName
            )
        }

        val scores = mutableMapOf<ExpenseCategory, Double>()
        for ((category, rules) in OUTFLOW_RULES) {
            var score = 0.0
            for (rule in rules) {
                if (matchesPhrase(normMerchant, rule.keyword)) {
                    score += rule.weight * MERCHANT_PRIORITY_MULTIPLIER
                } else if (matchesPhrase(normBody, rule.keyword)) {
                    score += rule.weight
                }
            }
            if (score > 0.0) {
                scores[category] = score
            }
        }

        val bestEntry = scores.maxByOrNull { it.value }
        val (selectedCategory, confidence) = if (bestEntry != null && bestEntry.value >= 1.5) {
            val totalScore = scores.values.sum().coerceAtLeast(bestEntry.value)
            val ratio = (bestEntry.value / totalScore).coerceIn(0.55, 0.98)
            bestEntry.key to ratio
        } else if (isPeerOrBankTransfer(normMerchant, normBody)) {
            ExpenseCategory.TRANSFER to 0.80
        } else {
            ExpenseCategory.OTHER to 0.50
        }

        val elapsedMs = (System.nanoTime() - startNanos) / 1_000_000.0
        return ClassificationResult(
            category = selectedCategory,
            confidence = confidence,
            durationMs = elapsedMs,
            engineName = engineName
        )
    }

    private fun classifyInflow(normMerchant: String, normBody: String): ExpenseCategory {
        val combined = "$normMerchant $normBody"
        val allowanceHints = listOf(
            "allowance", "baon", "scholarship", "stipend", "payroll", "salary",
            "mom", "dad", "mama", "papa", "parent", "refund", "refunded",
            "cashback", "rebate", "interest", "reward", "reimbursement"
        )
        if (allowanceHints.any { matchesPhrase(combined, it) }) {
            return ExpenseCategory.ALLOWANCE_INCOME
        }

        val selfTransferHints = listOf(
            "cashed in", "cash in", "cash-in", "topped up", "top up", "top-up",
            "added", "wallet reload", "self transfer", "7-eleven", "7 eleven",
            "cebuana", "palawan", "touchpay", "ecpay", "bpi online", "bdo online",
            "unionbank online", "instapay cash"
        )
        if (selfTransferHints.any { matchesPhrase(combined, it) }) {
            return ExpenseCategory.TRANSFER
        }

        // Default incoming funds from individuals/accounts for students are allowances/inflows.
        return ExpenseCategory.ALLOWANCE_INCOME
    }

    private fun isPeerOrBankTransfer(normMerchant: String, normBody: String): Boolean {
        val transferSignals = listOf(
            "express send", "sent php", "sent p ", "transferred", "instapay",
            "pesonet", "withdrawal", "withdrew", "atm", "account ending",
            "bank transfer", "send money", "gcash to", "maya to"
        )
        return transferSignals.any { normBody.contains(it) || normMerchant.contains(it) }
    }

    private fun normalize(text: String): String =
        text.lowercase(Locale.ROOT)
            .replace(Regex("[^a-z0-9\\s'-]"), " ")
            .replace(Regex("\\s+"), " ")
            .trim()

    private fun matchesPhrase(haystack: String, phrase: String): Boolean {
        if (haystack.isEmpty() || phrase.isEmpty()) return false
        val pattern = Regex("(^|\\s)${Regex.escape(phrase)}(\\s|$)")
        return pattern.containsMatchIn(haystack)
    }

    private data class KeywordRule(val keyword: String, val weight: Double = 2.0)

    companion object {
        private const val MERCHANT_PRIORITY_MULTIPLIER = 2.5

        private val OUTFLOW_RULES: Map<ExpenseCategory, List<KeywordRule>> = mapOf(
            ExpenseCategory.FOOD to listOf(
                KeywordRule("jollibee", 4.0),
                KeywordRule("mcdonald", 4.0),
                KeywordRule("mcdonalds", 4.0),
                KeywordRule("mcdo", 4.0),
                KeywordRule("chowking", 4.0),
                KeywordRule("mang inasal", 4.0),
                KeywordRule("greenwich", 4.0),
                KeywordRule("kfc", 4.0),
                KeywordRule("burger king", 4.0),
                KeywordRule("starbucks", 4.0),
                KeywordRule("dunkin", 3.5),
                KeywordRule("krispy kreme", 3.5),
                KeywordRule("tim hortons", 3.5),
                KeywordRule("bo's coffee", 3.5),
                KeywordRule("pickup coffee", 3.5),
                KeywordRule("zus coffee", 3.5),
                KeywordRule("coffee", 2.5),
                KeywordRule("cafe", 2.5),
                KeywordRule("milk tea", 3.0),
                KeywordRule("milktea", 3.0),
                KeywordRule("coco", 2.5),
                KeywordRule("gong cha", 3.5),
                KeywordRule("macao imperial", 3.5),
                KeywordRule("grabfood", 4.5),
                KeywordRule("foodpanda", 4.5),
                KeywordRule("shakey", 3.5),
                KeywordRule("yellow cab", 3.5),
                KeywordRule("pizza", 3.0),
                KeywordRule("potato corner", 3.5),
                KeywordRule("goldilocks", 3.0),
                KeywordRule("red ribbon", 3.0),
                KeywordRule("bakery", 2.5),
                KeywordRule("canteen", 3.5),
                KeywordRule("cafeteria", 3.5),
                KeywordRule("carinderia", 3.5),
                KeywordRule("karinderya", 3.5),
                KeywordRule("eatery", 3.0),
                KeywordRule("tapsilog", 3.0),
                KeywordRule("silog", 3.0),
                KeywordRule("pares", 3.0),
                KeywordRule("shawarma", 3.0),
                KeywordRule("ramen", 3.0),
                KeywordRule("samgyup", 3.0),
                KeywordRule("restaurant", 2.5),
                KeywordRule("bistro", 2.5),
                KeywordRule("grill", 2.0),
                KeywordRule("kitchen", 2.0),
                KeywordRule("7-eleven", 2.5),
                KeywordRule("7 eleven", 2.5),
                KeywordRule("711", 2.5),
                KeywordRule("alfamart", 2.5),
                KeywordRule("lawson", 2.5),
                KeywordRule("uncle john", 2.5),
                KeywordRule("ministop", 2.5),
                KeywordRule("puregold", 3.0),
                KeywordRule("savemore", 3.0),
                KeywordRule("supermarket", 3.0),
                KeywordRule("grocery", 3.0),
                KeywordRule("hypermarket", 3.0),
                KeywordRule("food", 2.0),
                KeywordRule("lunch", 2.5),
                KeywordRule("dinner", 2.5),
                KeywordRule("breakfast", 2.5),
                KeywordRule("merienda", 2.5),
                KeywordRule("snack", 2.0),
                KeywordRule("tokyo tokyo", 3.5),
                KeywordRule("bonchon", 3.5),
                KeywordRule("army navy", 3.5),
                KeywordRule("max's", 3.0),
                KeywordRule("kenny rogers", 3.5),
                KeywordRule("andoks", 3.5),
                KeywordRule("chooks", 3.5)
            ),
            ExpenseCategory.TRANSPORT to listOf(
                KeywordRule("grabcar", 4.5),
                KeywordRule("grabtaxi", 4.5),
                KeywordRule("angkas", 4.5),
                KeywordRule("joyride", 4.5),
                KeywordRule("move it", 4.5),
                KeywordRule("moveit", 4.5),
                KeywordRule("lalamove", 3.5),
                KeywordRule("jeep", 3.5),
                KeywordRule("jeepney", 3.5),
                KeywordRule("tricycle", 3.5),
                KeywordRule("bus", 2.5),
                KeywordRule("dltb", 3.5),
                KeywordRule("alps", 3.0),
                KeywordRule("jac liner", 3.5),
                KeywordRule("jam liner", 3.5),
                KeywordRule("victory liner", 3.5),
                KeywordRule("pitx", 3.0),
                KeywordRule("lrt", 3.5),
                KeywordRule("mrt", 3.5),
                KeywordRule("beep", 3.5),
                KeywordRule("easytrip", 3.5),
                KeywordRule("autosweep", 3.5),
                KeywordRule("toll", 3.0),
                KeywordRule("petron", 3.5),
                KeywordRule("shell", 3.5),
                KeywordRule("caltex", 3.5),
                KeywordRule("seaoil", 3.5),
                KeywordRule("cleanfuel", 3.5),
                KeywordRule("gas", 2.5),
                KeywordRule("fuel", 2.5),
                KeywordRule("parking", 3.0),
                KeywordRule("fare", 3.0),
                KeywordRule("commute", 3.0),
                KeywordRule("taxi", 3.0),
                KeywordRule("cebu pacific", 4.0),
                KeywordRule("airasia", 4.0),
                KeywordRule("philippine airlines", 4.0),
                KeywordRule("grab", 2.0)
            ),
            ExpenseCategory.EDUCATION to listOf(
                KeywordRule("batstateu", 4.5),
                KeywordRule("bsu", 3.5),
                KeywordRule("university", 3.5),
                KeywordRule("college", 3.5),
                KeywordRule("school", 3.5),
                KeywordRule("tuition", 4.5),
                KeywordRule("enrollment", 4.0),
                KeywordRule("registrar", 4.0),
                KeywordRule("national book store", 4.5),
                KeywordRule("national bookstore", 4.5),
                KeywordRule("fully booked", 4.0),
                KeywordRule("pandayan", 4.0),
                KeywordRule("bookstore", 3.5),
                KeywordRule("book store", 3.5),
                KeywordRule("expressions", 3.0),
                KeywordRule("print", 2.5),
                KeywordRule("printing", 3.5),
                KeywordRule("photocopy", 3.5),
                KeywordRule("xerox", 3.5),
                KeywordRule("binding", 3.0),
                KeywordRule("thesis", 3.5),
                KeywordRule("laboratory", 3.0),
                KeywordRule("library", 3.0),
                KeywordRule("coursera", 4.0),
                KeywordRule("udemy", 4.0),
                KeywordRule("canva", 3.5),
                KeywordRule("grammarly", 3.5),
                KeywordRule("notion", 3.0),
                KeywordRule("stationery", 3.5),
                KeywordRule("notebook", 3.0),
                KeywordRule("uniform", 3.0),
                KeywordRule("org fee", 3.5)
            ),
            ExpenseCategory.BILLS_UTILITIES to listOf(
                KeywordRule("buy load", 4.5),
                KeywordRule("bought load", 4.5),
                KeywordRule("prepaid load", 4.5),
                KeywordRule("load", 2.5),
                KeywordRule("globe", 3.0),
                KeywordRule("smart", 2.5),
                KeywordRule("dito", 3.0),
                KeywordRule("gomo", 3.5),
                KeywordRule("tnt", 3.0),
                KeywordRule("pldt", 4.5),
                KeywordRule("converge", 4.5),
                KeywordRule("sky fiber", 4.0),
                KeywordRule("meralco", 4.5),
                KeywordRule("batelec", 4.5),
                KeywordRule("primewater", 4.5),
                KeywordRule("maynilad", 4.5),
                KeywordRule("manila water", 4.5),
                KeywordRule("electric", 3.5),
                KeywordRule("electricity", 3.5),
                KeywordRule("water bill", 4.0),
                KeywordRule("internet", 3.5),
                KeywordRule("wifi", 3.0),
                KeywordRule("broadband", 3.5),
                KeywordRule("postpaid", 3.5),
                KeywordRule("dorm", 3.5),
                KeywordRule("dormitory", 3.5),
                KeywordRule("boarding house", 4.0),
                KeywordRule("rent", 3.5),
                KeywordRule("bills payment", 3.5),
                KeywordRule("bayad", 3.0),
                KeywordRule("utilities", 3.5)
            ),
            ExpenseCategory.SHOPPING to listOf(
                KeywordRule("shopee", 4.0),
                KeywordRule("lazada", 4.0),
                KeywordRule("tiktok shop", 4.0),
                KeywordRule("shein", 4.0),
                KeywordRule("uniqlo", 4.0),
                KeywordRule("bench", 3.0),
                KeywordRule("penshoppe", 3.5),
                KeywordRule("sm store", 3.5),
                KeywordRule("sm department", 3.5),
                KeywordRule("robinsons dept", 3.5),
                KeywordRule("miniso", 3.5),
                KeywordRule("mr diy", 3.5),
                KeywordRule("daiso", 3.5),
                KeywordRule("japan home", 3.5),
                KeywordRule("decathlon", 3.5),
                KeywordRule("datablitz", 3.5),
                KeywordRule("power mac", 4.0),
                KeywordRule("beyond the box", 3.5),
                KeywordRule("pc express", 3.5),
                KeywordRule("silicon valley", 3.5),
                KeywordRule("octagon", 3.0),
                KeywordRule("abenson", 3.5),
                KeywordRule("ace hardware", 3.5),
                KeywordRule("nike", 3.5),
                KeywordRule("adidas", 3.5),
                KeywordRule("mall", 2.0),
                KeywordRule("boutique", 2.5),
                KeywordRule("apparel", 3.0),
                KeywordRule("clothing", 3.0)
            ),
            ExpenseCategory.HEALTH to listOf(
                KeywordRule("mercury drug", 4.5),
                KeywordRule("watsons", 4.0),
                KeywordRule("southstar", 4.0),
                KeywordRule("south star drug", 4.5),
                KeywordRule("rose pharmacy", 4.5),
                KeywordRule("generics pharmacy", 4.5),
                KeywordRule("tgp", 3.5),
                KeywordRule("pharmacy", 4.0),
                KeywordRule("drugstore", 4.0),
                KeywordRule("clinic", 4.0),
                KeywordRule("hospital", 4.0),
                KeywordRule("dental", 4.0),
                KeywordRule("dentist", 4.0),
                KeywordRule("medical", 3.5),
                KeywordRule("medicine", 3.5),
                KeywordRule("vitamins", 3.5),
                KeywordRule("optical", 3.5),
                KeywordRule("gym", 3.5),
                KeywordRule("fitness", 3.5),
                KeywordRule("anytime fitness", 4.0),
                KeywordRule("health", 2.5)
            ),
            ExpenseCategory.ENTERTAINMENT to listOf(
                KeywordRule("netflix", 4.5),
                KeywordRule("spotify", 4.5),
                KeywordRule("youtube", 3.5),
                KeywordRule("disney", 4.0),
                KeywordRule("apple music", 4.0),
                KeywordRule("steam", 4.0),
                KeywordRule("valorant", 4.5),
                KeywordRule("riot", 3.5),
                KeywordRule("codashop", 4.5),
                KeywordRule("razer gold", 4.5),
                KeywordRule("garena", 4.5),
                KeywordRule("mobile legends", 4.5),
                KeywordRule("playstation", 4.0),
                KeywordRule("nintendo", 4.0),
                KeywordRule("sm cinema", 4.5),
                KeywordRule("cinema", 4.0),
                KeywordRule("movie", 3.5),
                KeywordRule("imax", 4.0),
                KeywordRule("timezone", 4.0),
                KeywordRule("quantum", 3.0),
                KeywordRule("arcade", 3.5),
                KeywordRule("karaoke", 3.5),
                KeywordRule("ktv", 3.5),
                KeywordRule("sm tickets", 4.0),
                KeywordRule("ticketnet", 4.0),
                KeywordRule("concert", 3.5),
                KeywordRule("gaming", 3.5)
            ),
            ExpenseCategory.TRANSFER to listOf(
                KeywordRule("atm", 4.0),
                KeywordRule("withdrawal", 4.0),
                KeywordRule("withdrew", 4.0),
                KeywordRule("instapay", 2.5),
                KeywordRule("pesonet", 2.5),
                KeywordRule("bank transfer", 3.5),
                KeywordRule("shopeepay", 2.5),
                KeywordRule("coins.ph", 2.5),
                KeywordRule("cash out", 3.5)
            )
        )
    }
}
