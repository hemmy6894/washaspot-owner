part of 'owner_repositories.dart';

String requestKey(String prefix) {
  final random = math.Random.secure();
  return '$prefix-${List.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}';
}

class ReportSchedule {
  ReportSchedule.fromJson(Map<String, Object?> row)
    : id = row['id'] as String,
      version = row['version'] as int,
      enabled = row['enabled'] as bool,
      frequency = row['frequency'] as String,
      time = row['time'] as String,
      format = row['format'] as String,
      type = row['report_type'] as String,
      next = row['next_local_date'] as String?,
      recipients = List<String>.from(row['recipients'] as List),
      sites = List<String>.from(row['site_ids'] as List);
  final String id, frequency, time, format, type;
  final String? next;
  final int version;
  final bool enabled;
  final List<String> recipients, sites;
}

class ReportDelivery {
  ReportDelivery.fromJson(Map<String, Object?> row)
    : id = row['id'] as String,
      scheduleId = row['schedule_id'] as String,
      status = row['status'] as String,
      email = row['recipient'] as String,
      attempts = row['attempts'] as int,
      version = row['version'] as int,
      date = DateTime.parse(row['scheduled_at'] as String).toLocal();
  final String id, scheduleId, status, email;
  final DateTime date;
  final int attempts, version;
}

class ReportCalendar {
  ReportCalendar.fromJson(Map<String, Object?> data)
    : timezone = data['timezone'] as String,
      sites = {
        for (final site in (data['sites'] as List).cast<Map<String, Object?>>())
          site['id'] as String: site['name'] as String,
      },
      recipients = List<String>.from(data['recipients'] as List),
      schedules = (data['schedules'] as List)
          .cast<Map<String, Object?>>()
          .map(ReportSchedule.fromJson)
          .toList(),
      deliveries = (data['deliveries'] as List)
          .cast<Map<String, Object?>>()
          .map(ReportDelivery.fromJson)
          .toList();
  final String timezone;
  final Map<String, String> sites;
  final List<String> recipients;
  final List<ReportSchedule> schedules;
  final List<ReportDelivery> deliveries;
}

class ScheduleRepository {
  ScheduleRepository(this._owner);
  final ApiOwnerRepository _owner;
  static const _path = '/api/v1/owner/reports/schedules';
  Future<ReportCalendar> fetch() async {
    try {
      return ReportCalendar.fromJson(await _owner._api.get(_path));
    } on OwnerApiException catch (e) {
      throw _owner._mapError(e);
    }
  }

  Future<void> save(
    Map<String, Object?> body, {
    ReportSchedule? previous,
    required String key,
  }) async {
    try {
      final data = previous == null
          ? await _owner._api.post(
              _path,
              body: body,
              headers: {'Idempotency-Key': key},
            )
          : await _owner._api.patch(
              '$_path/${previous.id}',
              body: {...body, 'version': previous.version},
            );
      if (data['id'] is! String ||
          (data['id'] as String).isEmpty ||
          data['version'] is! int ||
          (previous != null &&
              (data['id'] != previous.id ||
                  data['version'] != previous.version + 1))) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
    } on OwnerApiException catch (e) {
      throw _owner._mapError(e);
    }
  }

  Future<void> remove(ReportSchedule schedule) async {
    try {
      final result = await _owner._api.post(
        '$_path/${schedule.id}/delete',
        body: {'version': schedule.version},
      );
      if (result['id'] != schedule.id || result['deleted'] != true) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
    } on OwnerApiException catch (e) {
      throw _owner._mapError(e);
    }
  }

  Future<void> retry(ReportDelivery delivery) async {
    try {
      final result = await _owner._api.post(
        '$_path/${delivery.scheduleId}/deliveries/${delivery.id}/retry',
        body: {'attempts': delivery.attempts},
      );
      if (result['id'] != delivery.id || result['queued'] != true) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
    } on OwnerApiException catch (e) {
      throw _owner._mapError(e);
    }
  }
}
