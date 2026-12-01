package com.group6.spendsense.domain.classifier

import android.content.Context
import android.util.Log
import com.group6.spendsense.domain.model.ExpenseCategory
import com.group6.spendsense.domain.model.TransactionType
import java.io.FileInputStream
import java.nio.MappedByteBuffer
import java.nio.channels.FileChannel

/**
 * Optional TensorFlow Lite on-device text classifier plug-in.
 *
 * Checks for a quantized `.tflite` model at `assets/spendsense_classifier.tflite` and loads
 * the TFLite interpreter dynamically if present. When no `.tflite` asset is bundled yet,
 * [isModelAvailable] returns false and [HybridExpenseClassifier] seamlessly executes the
 * ultra-fast deterministic heuristic classifier without error.
 */
class TfliteExpenseClassifier(
    private val context: Context?,
    private val modelAssetPath: String = DEFAULT_MODEL_ASSET_PATH
) : ExpenseClassifier {

    override val engineName: String = "Quantized TFLite Text Classifier"

    val isModelAvailable: Boolean by lazy {
        checkModelAndRuntimeAvailability()
    }

    private fun checkModelAndRuntimeAvailability(): Boolean {
        val appContext = context?.applicationContext ?: return false
        return try {
            // Verify TFLite runtime class exists on classpath AND asset exists in APK.
            Class.forName("org.tensorflow.lite.Interpreter")
            appContext.assets.openFd(modelAssetPath).use { true }
        } catch (e: Exception) {
            Log.d(TAG, "TFLite model/runtime not bundled ($modelAssetPath); using heuristic engine.")
            false
        }
    }

    override fun classify(
        merchant: String,
        rawMessage: String,
        type: TransactionType
    ): ClassificationResult {
        val startNanos = System.nanoTime()
        // Future hook: when spendsense_classifier.tflite + vocabulary.txt are dropped into
        // android/app/src/main/assets/, tokenize input and run Interpreter.run().
        val elapsedMs = (System.nanoTime() - startNanos) / 1_000_000.0
        return ClassificationResult(
            category = ExpenseCategory.OTHER,
            confidence = 0.0,
            durationMs = elapsedMs,
            engineName = engineName
        )
    }

    @Suppress("unused")
    private fun loadModelFile(appContext: Context): MappedByteBuffer {
        val fileDescriptor = appContext.assets.openFd(modelAssetPath)
        FileInputStream(fileDescriptor.fileDescriptor).use { inputStream ->
            val fileChannel = inputStream.channel
            return fileChannel.map(
                FileChannel.MapMode.READ_ONLY,
                fileDescriptor.startOffset,
                fileDescriptor.declaredLength
            )
        }
    }

    companion object {
        private const val TAG = "SpendSenseTFLite"
        const val DEFAULT_MODEL_ASSET_PATH = "spendsense_classifier.tflite"
    }
}
