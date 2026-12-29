part of 'owner_repositories.dart';

class CommissionAccount {
  CommissionAccount.fromJson(Map<String, Object?> row)
    : id = row['agent_id'] as String,
      name = row['name'] as String,
      active = row['active'] as bool,
      rate = row['rate_bps'] as int,
      version = row['version'] as int,
      recorded = row['recorded'] as int,
      amount = (row['balance'] as Map<String, Object?>)['amount'] as int,
      count = (row['balance'] as Map<String, Object?>)['count'] as int,
      snapshot = (row['balance'] as Map<String, Object?>)['snapshot'] as String;
  final String id, name, snapshot;
  final bool active;
  final int rate, version, recorded, amount, count;
}

class Settlement {
  Settlement.fromJson(Map<String, Object?> row)
    : agentId = row['agent_id'] as String,
      reference = row['reference'] as String,
      amount = row['amount'] as int,
      date = DateTime.parse(row['created_at'] as String).toLocal();
  final String agentId, reference;
  final int amount;
  final DateTime date;
}

class CommissionLedger {
  CommissionLedger.fromJson(Map<String, Object?> body)
    : agents = (body['agents'] as List)
          .cast<Map<String, Object?>>()
          .map(CommissionAccount.fromJson)
          .toList(),
      history = (body['settlements'] as List)
          .cast<Map<String, Object?>>()
          .map(Settlement.fromJson)
          .toList() {
    if (body['currency'] != 'TZS') {
      throw const OwnerRepositoryException('invalidApiResponse');
    }
  }
  final List<CommissionAccount> agents;
  final List<Settlement> history;
}

class CommissionRepository {
  CommissionRepository(this._owner);
  final ApiOwnerRepository _owner;
  static const _path = '/api/v1/owner/agent-commissions';

  Future<CommissionLedger> fetch() async {
    try {
      return CommissionLedger.fromJson(await _owner._api.get(_path));
    } on OwnerApiException catch (e) {
      throw _owner._mapError(e);
    }
  }

  Future<void> changeRate(CommissionAccount agent, int rate) async {
    try {
      final result = await _owner._api.patch(
        '$_path/${agent.id}',
        body: {'version': agent.version, 'rate_bps': rate},
      );
      if (result['agent_id'] != agent.id ||
          result['rate_bps'] != rate ||
          result['version'] != agent.version + 1) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
    } on OwnerApiException catch (e) {
      throw _owner._mapError(e);
    }
  }

  Future<void> recordExternal(CommissionAccount agent, String reference) async {
    try {
      final result = await _owner._api.post(
        '$_path/${agent.id}/settlements',
        body: {
          'amount': agent.amount,
          'snapshot': agent.snapshot,
          'reference': reference,
          'confirmed_external_payment': true,
        },
      );
      if (result['id'] is! String ||
          (result['id'] as String).isEmpty ||
          result['agent_id'] != agent.id ||
          result['amount'] != agent.amount ||
          result['reference'] != reference.toUpperCase()) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
    } on OwnerApiException catch (e) {
      throw _owner._mapError(e);
    }
  }
}
