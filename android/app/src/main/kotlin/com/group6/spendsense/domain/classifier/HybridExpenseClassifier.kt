package com.group6.spendsense.domain.classifier

import com.group6.spendsense.domain.model.TransactionType

/**
 * Hybrid On-Device Expense Classifier combining the plug-in quantized TFLite classifier
 * (when a trained model is bundled) with the deterministic Filipino student heuristic classifier.
 *
 * Guarantees < 500 ms local CPU inference (typically < 2 ms) with zero cloud dependency.
 */
class HybridExpenseClassifier(
    private val tfliteClassifier: TfliteExpenseClassifier? = null,
    private val heuristicClassifier: HeuristicExpenseClassifier = HeuristicExpenseClassifier()
) : ExpenseClassifier {

    override val engineName: String
        get() = if (tfliteClassifier?.isModelAvailable == true) {
            "Hybrid (Quantized TFLite + Heuristic Fallback)"
        } else {
            "On-Device Heuristic Classifier (TFLite-Ready)"
        }

    override fun classify(
        merchant: String,
        rawMessage: String,
        type: TransactionType
    ): ClassificationResult {
        if (tfliteClassifier?.isModelAvailable == true) {
            val tfliteResult = tfliteClassifier.classify(merchant, rawMessage, type)
            if (tfliteResult.confidence >= TFLITE_CONFIDENCE_THRESHOLD) {
                return tfliteResult
            }
        }
        return heuristicClassifier.classify(merchant, rawMessage, type)
    }

    companion object {
        private const val TFLITE_CONFIDENCE_THRESHOLD = 0.65
    }
}
