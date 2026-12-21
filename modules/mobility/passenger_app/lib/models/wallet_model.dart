/// A saved payment method (2.15 Payments & Wallet).
class PaymentMethod {
  final String id;
  final String label;
  final String subtitle;
  final PaymentMethodType type;
  final bool isDefault;

  const PaymentMethod({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.type,
    this.isDefault = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'subtitle': subtitle,
        'type': type.name,
        'isDefault': isDefault,
      };

  factory PaymentMethod.fromJson(Map<String, dynamic> json) {
    return PaymentMethod(
      id: json['id'] as String,
      label: json['label'] as String,
      subtitle: json['subtitle'] as String,
      type: PaymentMethodType.values.firstWhere((t) => t.name == json['type'], orElse: () => PaymentMethodType.card),
      isDefault: json['isDefault'] as bool? ?? false,
    );
  }
}

enum PaymentMethodType { cash, card, bankTransfer, qr, wallet, corporate }

/// A single wallet transaction (top-up, ride charge, cashback, refund).
class WalletTransaction {
  final String id;
  final String label;
  final double amount; // positive = credit, negative = debit
  final DateTime date;
  final WalletTransactionType type;

  const WalletTransaction({
    required this.id,
    required this.label,
    required this.amount,
    required this.date,
    required this.type,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'amount': amount,
        'date': date.toIso8601String(),
        'type': type.name,
      };

  factory WalletTransaction.fromJson(Map<String, dynamic> json) {
    return WalletTransaction(
      id: json['id'] as String,
      label: json['label'] as String,
      amount: (json['amount'] as num).toDouble(),
      date: DateTime.tryParse(json['date'] as String) ?? DateTime.now(),
      type: WalletTransactionType.values
          .firstWhere((t) => t.name == json['type'], orElse: () => WalletTransactionType.topUp),
    );
  }
}

enum WalletTransactionType { topUp, rideCharge, cashback, refund, reward }

/// Wallet aggregate state.
class WalletState {
  final double balance;
  final bool autoTopUpEnabled;
  final double autoTopUpThreshold;
  final List<WalletTransaction> transactions;

  const WalletState({
    required this.balance,
    this.autoTopUpEnabled = false,
    this.autoTopUpThreshold = 50000,
    required this.transactions,
  });

  WalletState copyWith({
    double? balance,
    bool? autoTopUpEnabled,
    double? autoTopUpThreshold,
    List<WalletTransaction>? transactions,
  }) {
    return WalletState(
      balance: balance ?? this.balance,
      autoTopUpEnabled: autoTopUpEnabled ?? this.autoTopUpEnabled,
      autoTopUpThreshold: autoTopUpThreshold ?? this.autoTopUpThreshold,
      transactions: transactions ?? this.transactions,
    );
  }

  Map<String, dynamic> toJson() => {
        'balance': balance,
        'autoTopUpEnabled': autoTopUpEnabled,
        'autoTopUpThreshold': autoTopUpThreshold,
        'transactions': transactions.map((t) => t.toJson()).toList(),
      };

  factory WalletState.fromJson(Map<String, dynamic> json) {
    return WalletState(
      balance: (json['balance'] as num).toDouble(),
      autoTopUpEnabled: json['autoTopUpEnabled'] as bool? ?? false,
      autoTopUpThreshold: (json['autoTopUpThreshold'] as num?)?.toDouble() ?? 50000,
      transactions: (json['transactions'] as List)
          .map((t) => WalletTransaction.fromJson(t as Map<String, dynamic>))
          .toList(),
    );
  }
}
