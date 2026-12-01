package com.group6.spendsense.telephony

import com.group6.spendsense.domain.model.ExpenseCategory
import com.group6.spendsense.domain.model.SampleSmsTemplate
import com.group6.spendsense.domain.model.TransactionType

/**
 * Curated sample Philippine e-wallet & bank SMS payloads exposed to Flutter's built-in
 * "Simulated SMS Receiver" testing drawer for SIM-free live demonstration & evaluation.
 */
object SampleSmsBank {
    fun getTemplates(): List<SampleSmsTemplate> = listOf(
        SampleSmsTemplate(
            id = "gcash_food_jollibee",
            label = "GCash QR — Jollibee Lunch (₱185)",
            provider = "GCash",
            sender = "GCash",
            body = "You have paid PHP 185.00 to JOLLIBEE ALANGILAN via GCash on 2026-11-30 12:15 PM. Ref. No. 901234567801. New Balance: PHP 1,815.00.",
            expectedType = TransactionType.OUTFLOW,
            expectedCategory = ExpenseCategory.FOOD
        ),
        SampleSmsTemplate(
            id = "gcash_allowance_inflow",
            label = "GCash Receive — Weekly Allowance (₱2,000)",
            provider = "GCash",
            sender = "GCash",
            body = "You have received PHP 2,000.00 of GCash from MOM ALLOWANCE (09171234567) on 2026-11-30 08:00 AM. Your new balance is PHP 3,815.00. Ref. No. 901234567802.",
            expectedType = TransactionType.INFLOW,
            expectedCategory = ExpenseCategory.ALLOWANCE_INCOME
        ),
        SampleSmsTemplate(
            id = "gcash_load_prepaid",
            label = "GCash Buy Load — Mobile Data (₱99)",
            provider = "GCash",
            sender = "GCash",
            body = "You have bought Load worth PHP 99.00 for 09171234567. Ref. No. 901234567803. Your new balance is PHP 1,716.00.",
            expectedType = TransactionType.OUTFLOW,
            expectedCategory = ExpenseCategory.BILLS_UTILITIES
        ),
        SampleSmsTemplate(
            id = "maya_education_nbs",
            label = "Maya Card — National Book Store (₱345)",
            provider = "Maya",
            sender = "Maya",
            body = "Your Maya Visa card ending in 4321 was charged PHP 345.00 at NATIONAL BOOK STORE SM BATANGAS on 2026-11-30. Ref No: MYA2026113004. Available Balance: PHP 1,155.00.",
            expectedType = TransactionType.OUTFLOW,
            expectedCategory = ExpenseCategory.EDUCATION
        ),
        SampleSmsTemplate(
            id = "maya_coffee_starbucks",
            label = "Maya QR — Starbucks Study Coffee (₱210)",
            provider = "Maya",
            sender = "Maya",
            body = "You paid PHP 210.00 to STARBUCKS BATANGAS using Maya on 30 Nov 2026. Ref No: MYA2026113005. Available Balance: PHP 945.00.",
            expectedType = TransactionType.OUTFLOW,
            expectedCategory = ExpenseCategory.FOOD
        ),
        SampleSmsTemplate(
            id = "grabpay_commute",
            label = "GrabPay — GrabCar Commute (₱165)",
            provider = "GrabPay",
            sender = "GrabPay",
            body = "GrabPay: You paid PHP 165.00 to GrabCar on 30/11/2026. Ref: GP-88442211. New balance: PHP 435.00.",
            expectedType = TransactionType.OUTFLOW,
            expectedCategory = ExpenseCategory.TRANSPORT
        ),
        SampleSmsTemplate(
            id = "bdo_health_watsons",
            label = "BDO Debit — Watsons Pharmacy (₱420)",
            provider = "BDO",
            sender = "BDO Alert",
            body = "BDO Alert: PHP 420.00 was debited from your acct ending 5678 for POS Purchase at WATSONS SM BATANGAS on 11/30/26. Ref: BDO112233.",
            expectedType = TransactionType.OUTFLOW,
            expectedCategory = ExpenseCategory.HEALTH
        ),
        SampleSmsTemplate(
            id = "bpi_scholarship_inflow",
            label = "BPI Credit — Scholarship Stipend (₱5,000)",
            provider = "BPI",
            sender = "BPI",
            body = "BPI: PHP 5,000.00 has been credited to your account ending 9012 from SCHOLARSHIP STIPEND. Ref: BPI778900.",
            expectedType = TransactionType.INFLOW,
            expectedCategory = ExpenseCategory.ALLOWANCE_INCOME
        ),
        SampleSmsTemplate(
            id = "unionbank_angkas",
            label = "UnionBank — Angkas Ride (₱88)",
            provider = "UnionBank",
            sender = "UnionBank",
            body = "UnionBank: PHP 88.00 spent at ANGKAS using card ending 1122 on 30Nov2026. Ref: UB554433.",
            expectedType = TransactionType.OUTFLOW,
            expectedCategory = ExpenseCategory.TRANSPORT
        ),
        SampleSmsTemplate(
            id = "gcash_otp_ignored",
            label = "GCash OTP (Should Be Ignored)",
            provider = "GCash",
            sender = "GCash",
            body = "Your GCash OTP is 482910. Never share this code with anyone.",
            expectedType = TransactionType.OUTFLOW,
            expectedCategory = ExpenseCategory.OTHER
        )
    )
}
