class TxnItem {
  const TxnItem({
    required this.id,
    required this.title,
    required this.category,
    required this.amountCents,
    required this.occurredAtIso,
    required this.updatedAtIso,
    this.source = 'manual',
    this.metadata = const {},
  });

  final String id;
  final String title;
  final String category;
  final int amountCents;
  final String occurredAtIso;
  final String updatedAtIso;
  final String source;
  final Map<String, dynamic> metadata;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'amountCents': amountCents,
        'occurredAtIso': occurredAtIso,
        'updatedAtIso': updatedAtIso,
        'source': source,
        'metadata': metadata,
      };

  static TxnItem fromJson(Map<String, dynamic> json) => TxnItem(
        id: json['id'] as String,
        title: (json['title'] ?? json['merchant'] ?? 'Transaction') as String,
        category: (json['category'] ?? 'Other') as String,
        amountCents: (json['amount_cents'] ?? json['amountCents'] ?? 0).toInt(),
        occurredAtIso: (json['occurred_at'] ?? json['occurredAtIso']) as String,
        updatedAtIso: (json['updated_at'] ?? json['updatedAtIso'] ?? json['occurred_at'] ?? json['occurredAtIso']) as String,
        source: (json['source'] ?? 'manual') as String,
        metadata: (json['metadata'] as Map?)?.cast<String, dynamic>() ?? {},
      );
}

class BudgetItem {
  const BudgetItem({
    required this.category,
    required this.limitCents,
    required this.monthIso,
  });

  final String category;
  final int limitCents;
  final String monthIso;

  Map<String, dynamic> toJson() => {
        'category': category,
        'limitCents': limitCents,
        'monthIso': monthIso,
      };

  static BudgetItem fromJson(Map<String, dynamic> json) => BudgetItem(
        category: json['category'] as String,
        limitCents: (json['limit_cents'] as num).toInt(),
        monthIso: json['month'] as String,
      );
}

class WalletSnapshot {
  const WalletSnapshot({
    required this.balanceCents,
    required this.currency,
    required this.txns,
    this.budgets = const [],
  });

  final int balanceCents;
  final String currency;
  final List<TxnItem> txns;
  final List<BudgetItem> budgets;

  WalletSnapshot copyWith({
    int? balanceCents,
    String? currency,
    List<TxnItem>? txns,
    List<BudgetItem>? budgets,
  }) {
    return WalletSnapshot(
      balanceCents: balanceCents ?? this.balanceCents,
      currency: currency ?? this.currency,
      txns: txns ?? this.txns,
      budgets: budgets ?? this.budgets,
    );
  }
}

