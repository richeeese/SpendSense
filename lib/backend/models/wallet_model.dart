import 'enums.dart';

class WalletModel {
  const WalletModel({
    required this.id,
    required this.name,
    required this.type,
    required this.providerTag,
    required this.balance,
    required this.currency,
    required this.isDefault,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String name;
  final WalletType type;
  final String providerTag;
  final double balance;
  final String currency;
  final bool isDefault;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory WalletModel.fromMap(Map<Object?, Object?> map) {
    return WalletModel(
      id: (map['id'] as num).toInt(),
      name: (map['name'] as String?) ?? '',
      type: WalletType.fromWire(map['type'] as String?),
      providerTag: (map['providerTag'] as String?) ?? '',
      balance: ((map['balance'] as num?) ?? 0).toDouble(),
      currency: (map['currency'] as String?) ?? 'PHP',
      isDefault: (map['isDefault'] as bool?) ?? false,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        ((map['createdAt'] as num?) ?? 0).toInt(),
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        ((map['updatedAt'] as num?) ?? 0).toInt(),
      ),
    );
  }
}
