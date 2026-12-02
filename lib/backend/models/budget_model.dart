import 'enums.dart';

class BudgetModel {
  const BudgetModel({
    required this.id,
    required this.name,
    this.category,
    required this.limitAmount,
    required this.period,
    required this.warningThresholdPercent,
    required this.criticalThresholdPercent,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String name;
  final ExpenseCategory? category;
  final double limitAmount;
  final BudgetPeriod period;
  final double warningThresholdPercent;
  final double criticalThresholdPercent;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isOverallBudget => category == null;

  factory BudgetModel.fromMap(Map<Object?, Object?> map) {
    final rawCategory = map['category'] as String?;
    return BudgetModel(
      id: (map['id'] as num).toInt(),
      name: (map['name'] as String?) ?? '',
      category:
          rawCategory != null ? ExpenseCategory.fromWire(rawCategory) : null,
      limitAmount: ((map['limitAmount'] as num?) ?? 0).toDouble(),
      period: BudgetPeriod.fromWire(map['period'] as String?),
      warningThresholdPercent:
          ((map['warningThresholdPercent'] as num?) ?? 80.0).toDouble(),
      criticalThresholdPercent:
          ((map['criticalThresholdPercent'] as num?) ?? 100.0).toDouble(),
      isActive: (map['isActive'] as bool?) ?? true,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        ((map['createdAt'] as num?) ?? 0).toInt(),
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        ((map['updatedAt'] as num?) ?? 0).toInt(),
      ),
    );
  }
}

class BudgetStatusModel {
  const BudgetStatusModel({
    required this.budget,
    required this.spentAmount,
    required this.remainingAmount,
    required this.utilizationPercent,
    required this.severity,
    required this.periodStart,
    required this.periodEnd,
  });

  final BudgetModel budget;
  final double spentAmount;
  final double remainingAmount;
  final double utilizationPercent;
  final BudgetAlertSeverity severity;
  final DateTime periodStart;
  final DateTime periodEnd;

  static const int _maxDartEpochMillis = 8640000000000000;

  static DateTime _safeEpochMillis(int millis) {
    final clamped = millis.clamp(-_maxDartEpochMillis, _maxDartEpochMillis);
    return DateTime.fromMillisecondsSinceEpoch(clamped);
  }

  factory BudgetStatusModel.fromMap(Map<Object?, Object?> map) {
    return BudgetStatusModel(
      budget: BudgetModel.fromMap(map['budget'] as Map<Object?, Object?>),
      spentAmount: ((map['spentAmount'] as num?) ?? 0.0).toDouble(),
      remainingAmount: ((map['remainingAmount'] as num?) ?? 0.0).toDouble(),
      utilizationPercent:
          ((map['utilizationPercent'] as num?) ?? 0.0).toDouble(),
      severity: BudgetAlertSeverity.fromWire(map['severity'] as String?),
      periodStart: _safeEpochMillis(
        ((map['periodStartMillis'] as num?) ?? 0).toInt(),
      ),
      periodEnd: _safeEpochMillis(
        ((map['periodEndMillis'] as num?) ?? 0).toInt(),
      ),
    );
  }
}
