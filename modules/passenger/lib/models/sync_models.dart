/// A mutation that couldn't reach the "backend" because the device was
/// offline, queued locally and replayed once connectivity returns
/// (2.22 Offline & Connectivity). Kept intentionally generic (a type tag +
/// a JSON payload) so new action kinds don't need new queue plumbing.
class PendingAction {
  final String id;
  final SyncActionType type;
  final Map<String, dynamic> payload;
  final DateTime createdAt;

  const PendingAction({
    required this.id,
    required this.type,
    required this.payload,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'payload': payload,
        'createdAt': createdAt.toIso8601String(),
      };

  factory PendingAction.fromJson(Map<String, dynamic> json) {
    return PendingAction(
      id: json['id'] as String,
      type: SyncActionType.values.firstWhere((t) => t.name == json['type'], orElse: () => SyncActionType.walletTopUp),
      payload: Map<String, dynamic>.from(json['payload'] as Map),
      createdAt: DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now(),
    );
  }
}

enum SyncActionType { walletTopUp }

extension SyncActionTypeX on SyncActionType {
  String get description {
    switch (this) {
      case SyncActionType.walletTopUp:
        return 'Wallet top-up';
    }
  }
}
