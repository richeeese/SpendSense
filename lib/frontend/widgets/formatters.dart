import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

class SpendSenseFormat {
  SpendSenseFormat._();

  static String peso(double amount, {bool signed = false, bool hidden = false}) {
    if (hidden) return '₱ ••••••';
    final isNeg = amount < 0;
    final absVal = amount.abs();
    final parts = absVal.toStringAsFixed(2).split('.');
    final intPart = parts[0];
    final decPart = parts[1];

    final buf = StringBuffer();
    for (var i = 0; i < intPart.length; i++) {
      final remaining = intPart.length - i;
      buf.write(intPart[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buf.write(',');
      }
    }
    final prefix = isNeg
        ? '-₱'
        : signed && absVal > 0
            ? '+₱'
            : '₱';
    return '$prefix$buf.$decPart';
  }

  static String compactPeso(double amount) {
    final absVal = amount.abs();
    if (absVal >= 1000000) {
      return '₱${(amount / 1000000).toStringAsFixed(1)}M';
    }
    if (absVal >= 1000) {
      return '₱${(amount / 1000).toStringAsFixed(1)}k';
    }
    return '₱${amount.toStringAsFixed(0)}';
  }

  static String splitPesoWhole(double amount) {
    final formatted = peso(amount);
    return formatted.substring(0, formatted.length - 3);
  }

  static String splitPesoCents(double amount) {
    final formatted = peso(amount);
    return formatted.substring(formatted.length - 3);
  }

  static String shortDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(dt.year, dt.month, dt.day);
    final diffDays = today.difference(date).inDays;

    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';

    if (diffDays == 0) return 'Today, $hour12:$minute $ampm';
    if (diffDays == 1) return 'Yesterday, $hour12:$minute $ampm';
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  static String periodLabel(BudgetPeriod period) => switch (period) {
    BudgetPeriod.daily => 'Today',
    BudgetPeriod.weekly => 'This Week',
    BudgetPeriod.monthly => 'This Month',
    BudgetPeriod.allTime => 'All Time',
  };

  static IconData categoryIcon(ExpenseCategory category) => switch (category) {
    ExpenseCategory.food => Icons.restaurant_rounded,
    ExpenseCategory.transport => Icons.directions_bus_rounded,
    ExpenseCategory.education => Icons.school_rounded,
    ExpenseCategory.billsUtilities => Icons.bolt_rounded,
    ExpenseCategory.shopping => Icons.shopping_bag_rounded,
    ExpenseCategory.entertainment => Icons.headphones_rounded,
    ExpenseCategory.health => Icons.favorite_rounded,
    ExpenseCategory.allowanceIncome => Icons.savings_rounded,
    ExpenseCategory.transfer => Icons.swap_horiz_rounded,
    ExpenseCategory.other => Icons.category_rounded,
  };

  static Color categoryColor(ExpenseCategory category) => switch (category) {
    ExpenseCategory.food => const Color(0xFF15803D),
    ExpenseCategory.transport => const Color(0xFF0D9488),
    ExpenseCategory.education => const Color(0xFF2E7D32),
    ExpenseCategory.billsUtilities => const Color(0xFF65A30D),
    ExpenseCategory.shopping => const Color(0xFF059669),
    ExpenseCategory.entertainment => const Color(0xFF10B981),
    ExpenseCategory.health => const Color(0xFF16A34A),
    ExpenseCategory.allowanceIncome => const Color(0xFF22C55E),
    ExpenseCategory.transfer => const Color(0xFF0284C7),
    ExpenseCategory.other => const Color(0xFF64748B),
  };

  static IconData walletIcon(WalletModel wallet) {
    final tag = wallet.providerTag.toUpperCase();
    if (tag == 'CASH' || wallet.type == WalletType.cash) {
      return Icons.payments_rounded;
    }
    if (wallet.type == WalletType.bank) {
      return Icons.account_balance_rounded;
    }
    return Icons.account_balance_wallet_rounded;
  }

  static List<Color> walletGradient(WalletModel wallet) {
    return switch (wallet.providerTag.toUpperCase()) {
      'GCASH' => const [Color(0xFF065F46), Color(0xFF10B981)],
      'MAYA' => const [Color(0xFF14532D), Color(0xFF22C55E)],
      'GRABPAY' => const [Color(0xFF064E3B), Color(0xFF059669)],
      'BANK' => const [Color(0xFF1E3A2F), Color(0xFF2F6E4E)],
      _ => const [Color(0xFF1B4332), Color(0xFF40916C)],
    };
  }
}
