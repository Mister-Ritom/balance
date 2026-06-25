import "package:supabase_flutter/supabase_flutter.dart";

class BackendService {
  BackendService(this._client);

  final SupabaseClient _client;

  Future<Map<String, dynamic>> parseEntry(String text) async {
    final res = await _client.functions.invoke(
      "parse-entry",
      body: {"text": text, "currency": "USD"},
    );
    if (res.status != 200) {
      throw Exception('AI parse failed (${res.status}): ${res.data}');
    }
    return (res.data as Map?)?.cast<String, dynamic>() ?? {};
  }

  Future<Map<String, dynamic>> processReceiptBase64(String base64) async {
    final res = await _client.functions.invoke(
      "process-receipt",
      body: {"image_base64": base64},
    );
    return (res.data as Map?)?.cast<String, dynamic>() ?? {};
  }

  Future<Map<String, dynamic>> applyExpense({
    required int amountCents,
    required String category,
    required String source,
    String? merchant,
    String? note,
  }) async {
    final res = await _client.rpc(
      "apply_transaction",
      params: {
        "p_client_id": DateTime.now().microsecondsSinceEpoch.toString(),
        "p_amount_cents": amountCents,
        "p_type": "expense",
        "p_category": category,
        "p_occurred_at": DateTime.now().toIso8601String(),
        "p_merchant": merchant ?? note ?? "Manual Entry",
        "p_items": [],
        "p_metadata": {"note": note},
        "p_source": source,
      },
    );
    return (res as Map?)?.cast<String, dynamic>() ?? {};
  }

  Future<Map<String, dynamic>?> fetchProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    final res =
        await _client.from("profiles").select("currency,balance_cents").eq("user_id", user.id).maybeSingle();
    if (res == null) return null;
    return (res as Map).cast<String, dynamic>();
  }

  Future<List<Map<String, dynamic>>> fetchRecentTransactions({int limit = 50}) async {
    final user = _client.auth.currentUser;
    if (user == null) return const [];
    final res = await _client
        .from("transactions")
        .select("id,amount_cents,type,category,merchant,occurred_at")
        .eq("user_id", user.id)
        .order("occurred_at", ascending: false)
        .limit(limit);
    final list = (res as List).cast<Map>();
    return list.map((e) => e.cast<String, dynamic>()).toList();
  }

  Future<List<Map<String, dynamic>>> fetchBudgets() async {
    final user = _client.auth.currentUser;
    if (user == null) return const [];
    final res = await _client.from("budgets").select("category,limit_cents,month").eq("user_id", user.id);
    return (res as List).cast<Map>().map((e) => e.cast<String, dynamic>()).toList();
  }

  Future<void> upsertBudget({
    required String category,
    required int limitCents,
    required String month,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    await _client.from("budgets").upsert({
      "user_id": user.id,
      "category": category,
      "limit_cents": limitCents,
      "month": month,
      "updated_at": DateTime.now().toIso8601String(),
    });
  }
}

