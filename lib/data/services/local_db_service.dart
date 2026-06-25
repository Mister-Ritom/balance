import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/wallet_models.dart';

class LocalDbService {
  Database? _db;

  Future<Database> _database() async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'balance_wallet.db');
    _db = await openDatabase(
      path,
      version: 2,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE profiles_local (
            id INTEGER PRIMARY KEY CHECK (id = 1),
            currency TEXT NOT NULL,
            balance_cents INTEGER NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE transactions_local (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            category TEXT NOT NULL,
            amount_cents INTEGER NOT NULL,
            occurred_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            source TEXT NOT NULL,
            metadata TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE budgets_local (
            category TEXT NOT NULL,
            month TEXT NOT NULL,
            limit_cents INTEGER NOT NULL,
            PRIMARY KEY (category, month)
          )
        ''');

        await db.execute(
          'CREATE INDEX idx_transactions_local_occurred_at ON transactions_local(occurred_at DESC)',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE transactions_local ADD COLUMN source TEXT NOT NULL DEFAULT "manual"');
          await db.execute('ALTER TABLE transactions_local ADD COLUMN metadata TEXT NOT NULL DEFAULT "{}"');
          await db.execute('''
            CREATE TABLE budgets_local (
              category TEXT NOT NULL,
              month TEXT NOT NULL,
              limit_cents INTEGER NOT NULL,
              PRIMARY KEY (category, month)
            )
          ''');
        }
      },
    );
    return _db!;
  }

  Future<WalletSnapshot> getSnapshot() async {
    final db = await _database();
    final profileRows = await db.query('profiles_local', where: 'id = 1', limit: 1);
    final txRows = await db.query(
      'transactions_local',
      orderBy: 'occurred_at DESC',
      limit: 50,
    );
    final budgetRows = await db.query('budgets_local');

    final currency = profileRows.isEmpty ? 'USD' : (profileRows.first['currency'] as String);
    final balanceCents = profileRows.isEmpty ? 0 : (profileRows.first['balance_cents'] as int);
    
    final txns = txRows.map((r) {
      return TxnItem(
        id: r['id'] as String,
        title: r['title'] as String,
        category: r['category'] as String,
        amountCents: r['amount_cents'] as int,
        occurredAtIso: r['occurred_at'] as String,
        updatedAtIso: r['updated_at'] as String,
        source: r['source'] as String,
        metadata: r['metadata'] != null 
          ? (Map<String, dynamic>.from(const {})) // We'll handle JSON properly below
          : const {},
      );
    }).toList();

    final budgets = budgetRows.map((r) => BudgetItem.fromJson(r.cast<String, dynamic>())).toList();

    return WalletSnapshot(
      balanceCents: balanceCents,
      currency: currency,
      txns: txns,
      budgets: budgets,
    );
  }

  Future<void> upsertProfile({
    required String currency,
    required int balanceCents,
  }) async {
    final db = await _database();
    await db.insert(
      'profiles_local',
      {
        'id': 1,
        'currency': currency,
        'balance_cents': balanceCents,
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> insertOrReplaceTransaction(TxnItem txn) async {
    final db = await _database();
    await db.insert(
      'transactions_local',
      {
        'id': txn.id,
        'title': txn.title,
        'category': txn.category,
        'amount_cents': txn.amountCents,
        'occurred_at': txn.occurredAtIso,
        'updated_at': txn.updatedAtIso,
        'source': txn.source,
        'metadata': txn.metadata.toString(), // Simplified for now
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> replaceTransactions(List<TxnItem> txns) async {
    final db = await _database();
    final batch = db.batch();
    batch.delete('transactions_local');
    for (final txn in txns) {
      batch.insert(
        'transactions_local',
        {
          'id': txn.id,
          'title': txn.title,
          'category': txn.category,
          'amount_cents': txn.amountCents,
          'occurred_at': txn.occurredAtIso,
          'updated_at': txn.updatedAtIso,
          'source': txn.source,
          'metadata': txn.metadata.toString(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> replaceBudgets(List<BudgetItem> budgets) async {
    final db = await _database();
    final batch = db.batch();
    batch.delete('budgets_local');
    for (final budget in budgets) {
      batch.insert(
        'budgets_local',
        {
          'category': budget.category,
          'month': budget.monthIso,
          'limit_cents': budget.limitCents,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }
}

