import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/app_controller.dart';
import '../../shared/widgets/owner_layout.dart';
import '../../core/data/owner_repositories.dart';

export '../../shared/widgets/owner_layout.dart';

class BillingLayout extends OwnerLayout {
  BillingLayout(super.context);
  String get business =>
      context.watch<AppController>().owner?.businessName ?? 'WashaSpot';
  String money(String currency, int amount) =>
      '$currency ${NumberFormat.decimalPattern('en').format(amount)}';
  String month(DateTime? date) {
    if (date == null) return '—';
    final day = date.toLocal();
    return "${strings.text('month${day.month}')} ${day.year}";
  }

  String nextDate(DateTime? date) {
    if (date == null) return '—';
    final day = date.toLocal();
    final name = strings.text('month${day.month}');
    return '${day.day} ${name.substring(0, 3)} ${day.year}';
  }

  String invoiceLabel(String id) => id.length <= 14
      ? '#$id'
      : '#…${id.substring(id.length - 8).toUpperCase()}';
  String invoiceState(OwnerInvoice invoice) => switch (invoice.status) {
    'CONFIRMED' => l('Paid', 'Imelipwa'),
    'FAILED' => strings.text('failed'),
    'PENDING' || 'UNPAID' => l('Unpaid', 'Haijalipwa'),
    _ => l('Unverified', 'Haijathibitishwa'),
  };
  Widget readState(
    String title,
    AsyncSnapshot<Object?> state,
    VoidCallback retry,
  ) {
    final error = state.error;
    return page(title, [
      gap(65),
      if (error != null) ...[
        txt(
          strings.text(
            error is OwnerRepositoryException
                ? error.messageKey
                : 'apiRequestFailed',
          ),
          16,
          ink,
          reg,
          TextAlign.center,
        ),
        gap(22),
        primary(strings.text('retry'), onPressed: retry),
      ] else
        const Center(child: CircularProgressIndicator()),
    ]);
  }
}
