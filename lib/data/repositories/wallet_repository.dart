import 'dart:math';
import 'package:flutter/foundation.dart';

import '../models/wallet_models.dart';
import '../services/backend_service.dart';
import '../services/local_db_service.dart';

class WalletRepository {
  WalletRepository({
    required this.localDb,
    required this.backend,
  });

  final LocalDbService localDb;
  final BackendService backend;

  Future<WalletSnapshot> readLocal() => localDb.getSnapshot();

  Future<WalletSnapshot> syncFromRemote() async {
    final profile = await backend.fetchProfile();
    final txRows = await backend.fetchRecentTransactions(limit: 50);
    final budgetRows = await backend.fetchBudgets();

    if (profile != null) {
      await localDb.upsertProfile(
        currency: profile['currency'] as String,
        balanceCents: profile['balance_cents'] as int,
      );
    }

    final txns = txRows.map((row) => TxnItem.fromJson(row)).toList();
    await localDb.replaceTransactions(txns);

    final budgets = budgetRows.map((row) => BudgetItem.fromJson(row)).toList();
    await localDb.replaceBudgets(budgets);

    return localDb.getSnapshot();
  }

  Future<WalletSnapshot> addManualExpense({
    required int amountCents,
    required String category,
    required String note,
  }) async {
    final current = await localDb.getSnapshot();
    final now = DateTime.now().toIso8601String();
    final localTxn = TxnItem(
      id: 'local-${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(9999)}',
      title: note.isNotEmpty ? note : category,
      category: category,
      amountCents: -amountCents,
      occurredAtIso: now,
      updatedAtIso: now,
      source: 'manual',
      metadata: {'note': note},
    );

    await localDb.insertOrReplaceTransaction(localTxn);
    await localDb.upsertProfile(
      currency: current.currency,
      balanceCents: current.balanceCents - amountCents,
    );

    // Best-effort cloud backup; local write already succeeded.
    try {
      await backend.applyExpense(
        amountCents: amountCents,
        category: category,
        source: 'manual',
        note: note,
      );
      return await syncFromRemote();
    } catch (_) {
      return localDb.getSnapshot();
    }
  }

  Future<void> migrateGuestData() async {
    final snapshot = await localDb.getSnapshot();
    final guestTxns = snapshot.txns.where((tx) => tx.id.startsWith('local-')).toList();

    for (final tx in guestTxns) {
      try {
        await backend.applyExpense(
          amountCents: tx.amountCents.abs(),
          category: tx.category,
          source: 'manual',
          note: tx.title,
        );
      } catch (e) {
        // Log or handle error, but continue with others
        debugPrint('Failed to migrate transaction ${tx.id}: $e');
      }
    }
    await syncFromRemote();
  }
}

