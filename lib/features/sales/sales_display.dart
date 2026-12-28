import 'package:intl/intl.dart';

import '../../app/app_strings.dart';
import '../../core/data/owner_repositories.dart';

String saleAmount(OwnerGuestSale sale) =>
    '${sale.currency} ${NumberFormat.decimalPattern('en').format(sale.amount)}';

String orderLabel(String saleId, AppStrings strings) {
  final shortId = saleId.startsWith('fixture-sale-')
      ? saleId.substring('fixture-sale-'.length)
      : saleId.length > 12
      ? saleId.substring(0, 8).toUpperCase()
      : saleId;
  return '${strings.text('order')} $shortId';
}

String saleStatusLabel(String status, AppStrings strings) => switch (status) {
  'CONFIRMED' => strings.text('confirmed'),
  'PENDING' => strings.text('pendingFilter'),
  'FAILED' => strings.text('failedFilter'),
  _ => strings.text('paymentUnconfirmed'),
};

String saleStatusHint(String status, AppStrings strings) =>
    status == 'CONFIRMED'
    ? strings.text('countedAsSale')
    : strings.text('notCountedAsSale');

String saleReadError(Object? error, AppStrings strings) =>
    error is OwnerRepositoryException
    ? strings.text(error.messageKey)
    : strings.text('salesLoadFailed');
