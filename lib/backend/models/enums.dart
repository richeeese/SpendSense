enum TransactionType {
  inflow('INFLOW'),
  outflow('OUTFLOW');

  const TransactionType(this.wireValue);
  final String wireValue;

  static TransactionType fromWire(String? value) {
    return TransactionType.values.firstWhere(
      (e) => e.wireValue.toUpperCase() == value?.toUpperCase(),
      orElse: () => TransactionType.outflow,
    );
  }
}

enum TransactionSource {
  smsAuto('SMS_AUTO'),
  smsInboxImport('SMS_INBOX_IMPORT'),
  smsSimulated('SMS_SIMULATED'),
  manual('MANUAL');

  const TransactionSource(this.wireValue);
  final String wireValue;

  static TransactionSource fromWire(String? value) {
    return TransactionSource.values.firstWhere(
      (e) => e.wireValue.toUpperCase() == value?.toUpperCase(),
      orElse: () => TransactionSource.manual,
    );
  }
}

enum WalletType {
  cash('CASH'),
  ewallet('EWALLET'),
  bank('BANK');

  const WalletType(this.wireValue);
  final String wireValue;

  static WalletType fromWire(String? value) {
    return WalletType.values.firstWhere(
      (e) => e.wireValue.toUpperCase() == value?.toUpperCase(),
      orElse: () => WalletType.cash,
    );
  }
}

enum ExpenseCategory {
  food('FOOD', 'Food & Dining'),
  transport('TRANSPORT', 'Transport & Commute'),
  education('EDUCATION', 'Education & School'),
  billsUtilities('BILLS_UTILITIES', 'Bills & Load'),
  shopping('SHOPPING', 'Shopping & Supplies'),
  entertainment('ENTERTAINMENT', 'Entertainment'),
  health('HEALTH', 'Health & Wellness'),
  allowanceIncome('ALLOWANCE_INCOME', 'Allowance & Income'),
  transfer('TRANSFER', 'Transfer & Cash-In'),
  other('OTHER', 'Other');

  const ExpenseCategory(this.wireValue, this.displayName);
  final String wireValue;
  final String displayName;

  static ExpenseCategory fromWire(String? value) {
    return ExpenseCategory.values.firstWhere(
      (e) => e.wireValue.toUpperCase() == value?.toUpperCase(),
      orElse: () => ExpenseCategory.other,
    );
  }
}

enum BudgetPeriod {
  daily('DAILY'),
  weekly('WEEKLY'),
  monthly('MONTHLY'),
  allTime('ALL_TIME');

  const BudgetPeriod(this.wireValue);
  final String wireValue;

  static BudgetPeriod fromWire(String? value) {
    return BudgetPeriod.values.firstWhere(
      (e) => e.wireValue.toUpperCase() == value?.toUpperCase(),
      orElse: () => BudgetPeriod.weekly,
    );
  }
}

enum BudgetAlertSeverity {
  ok('OK'),
  warning('WARNING'),
  exceeded('EXCEEDED');

  const BudgetAlertSeverity(this.wireValue);
  final String wireValue;

  static BudgetAlertSeverity fromWire(String? value) {
    return BudgetAlertSeverity.values.firstWhere(
      (e) => e.wireValue.toUpperCase() == value?.toUpperCase(),
      orElse: () => BudgetAlertSeverity.ok,
    );
  }
}
