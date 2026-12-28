import '../../app/app_strings.dart';

String ownerDayMonth(AppStrings strings, DateTime date) =>
    '${date.day} ${strings.text('month${date.month}')}';
