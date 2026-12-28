import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class RenewalAttemptRecord {
  const RenewalAttemptRecord({
    required this.idempotencyKey,
    this.renewalId,
    this.blocked = false,
  });

  final String idempotencyKey;
  final String? renewalId;
  final bool blocked;
}

class RenewalAttemptStore {
  const RenewalAttemptStore();

  String _key(String ownerKey, String invoiceId) =>
      'owner-renewal-attempt:$ownerKey:$invoiceId';

  Future<RenewalAttemptRecord?> read(String ownerKey, String invoiceId) async {
    final preferences = await SharedPreferences.getInstance();
    final value = preferences.getString(_key(ownerKey, invoiceId));
    if (value == null) return null;
    try {
      final data = jsonDecode(value) as Map<String, dynamic>;
      final idempotencyKey = data['idempotency_key'] as String?;
      if (idempotencyKey == null || idempotencyKey.isEmpty) return null;
      return RenewalAttemptRecord(
        idempotencyKey: idempotencyKey,
        renewalId: data['renewal_id'] as String?,
        blocked: data['blocked'] == true,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<void> write(
    String ownerKey,
    String invoiceId,
    RenewalAttemptRecord record,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _key(ownerKey, invoiceId),
      jsonEncode({
        'idempotency_key': record.idempotencyKey,
        'renewal_id': record.renewalId,
        'blocked': record.blocked,
      }),
    );
  }

  Future<void> clear(String ownerKey, String invoiceId) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_key(ownerKey, invoiceId));
  }
}
