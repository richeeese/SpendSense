package com.group6.spendsense

import android.content.Context
import com.group6.spendsense.budget.BudgetNotificationHelper
import com.group6.spendsense.data.local.SpendSenseDatabase
import com.group6.spendsense.data.repository.SpendSenseRepository
import com.group6.spendsense.domain.classifier.HeuristicExpenseClassifier
import com.group6.spendsense.domain.classifier.HybridExpenseClassifier
import com.group6.spendsense.domain.classifier.TfliteExpenseClassifier
import com.group6.spendsense.security.DatabasePassphraseProvider
import com.group6.spendsense.security.KeyStoreManager
import com.group6.spendsense.telephony.SmsInboxScanner
import com.group6.spendsense.telephony.SmsIngestionPipeline
import com.group6.spendsense.telephony.SmsRegexParser
import com.group6.spendsense.viewmodel.SpendSenseViewModel

/**
 * Thread-safe singleton service locator for SpendSense's native Kotlin backend.
 *
 * Ensures that both [MainActivity] (Flutter Platform Channel bridge) and background
 * [com.group6.spendsense.telephony.SmsBroadcastReceiver] share a single encrypted
 * SQLCipher Room database, KeyStore manager, repository, and event stream.
 */
class SpendSenseBackend private constructor(appContext: Context) {

    val keyStoreManager: KeyStoreManager = KeyStoreManager()

    private val passphraseProvider: DatabasePassphraseProvider =
        DatabasePassphraseProvider(appContext, keyStoreManager)

    val database: SpendSenseDatabase =
        SpendSenseDatabase.getInstance(appContext, passphraseProvider)

    val notificationHelper: BudgetNotificationHelper = BudgetNotificationHelper(appContext)

    val classifier: HybridExpenseClassifier = HybridExpenseClassifier(
        tfliteClassifier = TfliteExpenseClassifier(appContext),
        heuristicClassifier = HeuristicExpenseClassifier()
    )

    val smsParser: SmsRegexParser = SmsRegexParser(classifier = classifier)

    val repository: SpendSenseRepository = SpendSenseRepository(
        appContext = appContext,
        database = database,
        keyStoreManager = keyStoreManager,
        notificationHelper = notificationHelper,
        classifierBackendNameProvider = { classifier.engineName }
    )

    val smsIngestionPipeline: SmsIngestionPipeline = SmsIngestionPipeline(
        parser = smsParser,
        repository = repository
    )

    val smsInboxScanner: SmsInboxScanner = SmsInboxScanner(
        appContext = appContext,
        parser = smsParser,
        repository = repository
    )

    val viewModel: SpendSenseViewModel = SpendSenseViewModel(
        repository = repository,
        smsPipeline = smsIngestionPipeline,
        smsInboxScanner = smsInboxScanner
    )

    companion object {
        @Volatile
        private var instance: SpendSenseBackend? = null

        fun getInstance(context: Context): SpendSenseBackend {
            return instance ?: synchronized(this) {
                instance ?: SpendSenseBackend(context.applicationContext).also { instance = it }
            }
        }
    }
}
