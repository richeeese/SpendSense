import 'budget_model.dart';
import 'enums.dart';
import 'wallet_model.dart';

class CategoryTotalModel {
  const CategoryTotalModel({
    required this.category,
    required this.totalAmount,
    required this.transactionCount,
    required this.percentageOfOutflow,
  });

  final ExpenseCategory category;
  final double totalAmount;
  final int transactionCount;
  final double percentageOfOutflow;

  factory CategoryTotalModel.fromMap(Map<Object?, Object?> map) {
    return CategoryTotalModel(
      category: ExpenseCategory.fromWire(map['category'] as String?),
      totalAmount: ((map['totalAmount'] as num?) ?? 0.0).toDouble(),
      transactionCount: ((map['transactionCount'] as num?) ?? 0).toInt(),
      percentageOfOutflow:
          ((map['percentageOfOutflow'] as num?) ?? 0.0).toDouble(),
    );
  }
}

class DashboardSummaryModel {
  const DashboardSummaryModel({
    required this.totalBalance,
    required this.periodInflow,
    required this.periodOutflow,
    required this.netCashFlow,
    required this.periodStart,
    required this.periodEnd,
    required this.totalTransactionCount,
    required this.pendingReviewCount,
    required this.wallets,
    required this.categoryBreakdown,
    required this.budgetStatuses,
  });

  final double totalBalance;
  final double periodInflow;
  final double periodOutflow;
  final double netCashFlow;
  final DateTime periodStart;
  final DateTime periodEnd;
  final int totalTransactionCount;
  final int pendingReviewCount;
  final List<WalletModel> wallets;
  final List<CategoryTotalModel> categoryBreakdown;
  final List<BudgetStatusModel> budgetStatuses;

  static const int _maxDartEpochMillis = 8640000000000000;

  static DateTime _safeEpochMillis(int millis) {
    final clamped = millis.clamp(-_maxDartEpochMillis, _maxDartEpochMillis);
    return DateTime.fromMillisecondsSinceEpoch(clamped);
  }

  factory DashboardSummaryModel.fromMap(Map<Object?, Object?> map) {
    final rawWallets = (map['wallets'] as List<Object?>?) ?? const [];
    final rawCategories =
        (map['categoryBreakdown'] as List<Object?>?) ?? const [];
    final rawBudgets = (map['budgetStatuses'] as List<Object?>?) ?? const [];

    return DashboardSummaryModel(
      totalBalance: ((map['totalBalance'] as num?) ?? 0.0).toDouble(),
      periodInflow: ((map['periodInflow'] as num?) ?? 0.0).toDouble(),
      periodOutflow: ((map['periodOutflow'] as num?) ?? 0.0).toDouble(),
      netCashFlow: ((map['netCashFlow'] as num?) ?? 0.0).toDouble(),
      periodStart: _safeEpochMillis(
        ((map['periodStartMillis'] as num?) ?? 0).toInt(),
      ),
      periodEnd: _safeEpochMillis(
        ((map['periodEndMillis'] as num?) ?? 0).toInt(),
      ),
      totalTransactionCount:
          ((map['totalTransactionCount'] as num?) ?? 0).toInt(),
      pendingReviewCount: ((map['pendingReviewCount'] as num?) ?? 0).toInt(),
      wallets: rawWallets
          .whereType<Map<Object?, Object?>>()
          .map(WalletModel.fromMap)
          .toList(),
      categoryBreakdown: rawCategories
          .whereType<Map<Object?, Object?>>()
          .map(CategoryTotalModel.fromMap)
          .toList(),
      budgetStatuses: rawBudgets
          .whereType<Map<Object?, Object?>>()
          .map(BudgetStatusModel.fromMap)
          .toList(),
    );
  }
}
