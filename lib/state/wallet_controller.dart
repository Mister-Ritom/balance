import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/wallet_models.dart';
import 'providers.dart';

class WalletController extends AsyncNotifier<WalletSnapshot> {
  @override
  Future<WalletSnapshot> build() async {
    final repo = ref.watch(walletRepositoryProvider);
    final isGuest = ref.watch(isGuestProvider);
    
    // Always start with local data for snappy UI
    final local = await repo.readLocal();
    
    // Background sync if not in local-only guest mode
    if (!isGuest) {
      Future.microtask(() async {
        try {
          final remote = await repo.syncFromRemote();
          state = AsyncData(remote);
        } catch (e) {
          debugPrint('Background sync failed: $e');
        }
      });
    }
    
    return local;
  }

  Future<void> refreshFromCloud() async {
    final isGuest = ref.read(isGuestProvider);
    if (isGuest) return;
    
    final repo = ref.read(walletRepositoryProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(repo.syncFromRemote);
  }

  Future<void> addManualExpense({
    required int amountCents,
    required String category,
    required String note,
  }) async {
    final repo = ref.read(walletRepositoryProvider);
    final isGuest = ref.read(isGuestProvider);

    if (isGuest) {
      // Local-only update for guest mode
      final current = await repo.readLocal();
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
      await ref.read(localDbServiceProvider).insertOrReplaceTransaction(localTxn);
      await ref.read(localDbServiceProvider).upsertProfile(
        currency: current.currency,
        balanceCents: current.balanceCents - amountCents,
      );
      state = AsyncData(await repo.readLocal());
    } else {
      final updated = await repo.addManualExpense(
        amountCents: amountCents,
        category: category,
        note: note,
      );
      state = AsyncData(updated);
    }
  }

  Future<void> setBudget({
    required String category,
    required int limitCents,
  }) async {
    final repo = ref.read(walletRepositoryProvider);
    final month = DateTime.now().toIso8601String().substring(0, 7); // YYYY-MM
    
    final budget = BudgetItem(
      category: category,
      limitCents: limitCents,
      monthIso: month,
    );
    
    await ref.read(localDbServiceProvider).replaceBudgets([budget]);
    
    // Sync to cloud if not guest
    final isGuest = ref.read(isGuestProvider);
    if (!isGuest) {
      await ref.read(backendServiceProvider).upsertBudget(
        category: category,
        limitCents: limitCents,
        month: month,
      );
    }
    
    state = AsyncData(await repo.readLocal());
  }
}

final walletControllerProvider =
    AsyncNotifierProvider<WalletController, WalletSnapshot>(WalletController.new);

