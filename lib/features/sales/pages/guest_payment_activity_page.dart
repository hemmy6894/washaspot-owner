import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';
import '../sales_display.dart';
import '../widgets/sales_bottom_navigation.dart';
import 'payment_detail_page.dart';

class GuestPaymentActivityPage extends StatefulWidget {
  const GuestPaymentActivityPage({super.key});

  @override
  State<GuestPaymentActivityPage> createState() =>
      _GuestPaymentActivityPageState();
}

class _GuestPaymentActivityPageState extends State<GuestPaymentActivityPage> {
  String _filter = 'all';
  String? _selectedSaleId;
  late Future<OwnerSalesPage> _firstPage;
  final List<OwnerGuestSale> _extraSales = [];
  int _nextPage = 2;
  bool? _hasMore;
  bool _loadingMore = false;
  String? _moreError;
  int _requestGeneration = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _requestGeneration++;
    final status = switch (_filter) {
      'confirmed' => 'CONFIRMED',
      'pending' => 'PENDING',
      'failed' => 'FAILED',
      'review' => 'RECONCILIATION_REQUIRED',
      _ => null,
    };
    _extraSales.clear();
    _nextPage = 2;
    _hasMore = null;
    _loadingMore = false;
    _moreError = null;
    _firstPage = context.read<SalesRepository>().fetchGuestSalesPage(
      status: status,
      page: 1,
    );
  }

  Future<void> _loadMore() async {
    if (_loadingMore) return;
    final generation = _requestGeneration;
    final repository = context.read<SalesRepository>();
    setState(() {
      _loadingMore = true;
      _moreError = null;
    });
    final status = switch (_filter) {
      'confirmed' => 'CONFIRMED',
      'pending' => 'PENDING',
      'failed' => 'FAILED',
      'review' => 'RECONCILIATION_REQUIRED',
      _ => null,
    };
    try {
      final result = await repository.fetchGuestSalesPage(
        status: status,
        page: _nextPage,
      );
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        _extraSales.addAll(result.sales);
        _nextPage++;
        _hasMore = result.hasMore;
      });
    } catch (error) {
      if (mounted && generation == _requestGeneration) {
        setState(
          () => _moreError = error is OwnerRepositoryException
              ? error.messageKey
              : 'salesLoadFailed',
        );
      }
    } finally {
      if (mounted && generation == _requestGeneration) {
        setState(() => _loadingMore = false);
      }
    }
  }

  List<OwnerGuestSale> _allSales(OwnerSalesPage? firstPage) => [
    ...?firstPage?.sales,
    ..._extraSales,
  ];

  void _reload() => setState(_load);

  Future<void> _open(String saleId) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PaymentDetailPage(saleId: saleId),
      ),
    );
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: OwnerAppBar(
        title: strings.text('paymentActivity'),
        showDivider: true,
      ),
      bottomNavigationBar: const SalesBottomNavigation(),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                children: [
                  Text(
                    '${strings.text('allSites')} · ${strings.text('recent')}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      for (final filter in ['all', 'confirmed', 'pending']) ...[
                        ChoiceChip(
                          label: Text(
                            strings.text(
                              filter == 'pending' ? 'pendingFilter' : filter,
                            ),
                          ),
                          labelStyle: theme.textTheme.labelSmall?.copyWith(
                            color: _filter == filter
                                ? context.ownerColors.accent
                                : theme.colorScheme.onSurface,
                          ),
                          selectedColor:
                              theme.colorScheme.surfaceContainerHighest,
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          showCheckmark: false,
                          selected: _filter == filter,
                          onSelected: (_) => setState(() {
                            _filter = filter;
                            _selectedSaleId = null;
                            _load();
                          }),
                        ),
                        const SizedBox(width: 6),
                      ],
                      PopupMenuButton<String>(
                        tooltip: strings.text('filterByStatus'),
                        icon: const Icon(Icons.more_horiz),
                        onSelected: (filter) => setState(() {
                          _filter = filter;
                          _selectedSaleId = null;
                          _load();
                        }),
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'failed',
                            child: Text(strings.text('failedFilter')),
                          ),
                          PopupMenuItem(
                            value: 'review',
                            child: Text(strings.text('paymentUnconfirmed')),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FutureBuilder<OwnerSalesPage>(
                    future: _firstPage,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Card(
                          child: ListTile(
                            leading: CircularProgressIndicator(),
                            title: Text('…'),
                          ),
                        );
                      }
                      if (snapshot.hasError) {
                        return Card(
                          child: ListTile(
                            title: Text(saleReadError(snapshot.error, strings)),
                            trailing: IconButton(
                              onPressed: _reload,
                              icon: const Icon(Icons.refresh),
                            ),
                          ),
                        );
                      }
                      final sales = _allSales(snapshot.data);
                      if (sales.isEmpty) {
                        return Card(
                          child: ListTile(
                            title: Text(strings.text('noGuestSales')),
                          ),
                        );
                      }
                      return Column(
                        children: [
                          Card(
                            margin: EdgeInsets.zero,
                            child: Column(
                              children: [
                                for (
                                  var index = 0;
                                  index < sales.length;
                                  index++
                                ) ...[
                                  if (index != 0)
                                    Divider(
                                      height: 1,
                                      indent: 14,
                                      endIndent: 14,
                                      color: theme.colorScheme.outline,
                                    ),
                                  ListTile(
                                    title: Text(
                                      '${orderLabel(sales[index].saleId, strings)} · ${saleAmount(sales[index])}',
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    subtitle: Text(
                                      '${saleStatusLabel(sales[index].status, strings)} · ${saleStatusHint(sales[index].status, strings)}',
                                    ),
                                    trailing: const Icon(
                                      Icons.chevron_right_rounded,
                                    ),
                                    onTap: () {
                                      setState(
                                        () => _selectedSaleId =
                                            sales[index].saleId,
                                      );
                                      _open(sales[index].saleId);
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if ((_hasMore ?? snapshot.data?.hasMore ?? false) ||
                              _moreError != null) ...[
                            const SizedBox(height: 8),
                            if (_moreError != null)
                              Text(
                                strings.text(_moreError!),
                                style: theme.textTheme.bodySmall,
                              ),
                            TextButton(
                              onPressed: _loadingMore ? null : _loadMore,
                              child: Text(
                                _loadingMore ? '…' : strings.text('loadMore'),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
              child: Column(
                children: [
                  FutureBuilder<OwnerSalesPage>(
                    future: _firstPage,
                    builder: (context, snapshot) {
                      final sales = _allSales(snapshot.data);
                      final selected =
                          sales
                              .where((sale) => sale.saleId == _selectedSaleId)
                              .firstOrNull ??
                          sales.firstOrNull;
                      return PrimaryButton(
                        label: strings.text('openSelectedPayment'),
                        enabled: selected != null,
                        onPressed: selected == null
                            ? null
                            : () => _open(selected.saleId),
                      );
                    },
                  ),
                  SecondaryTextButton(
                    foregroundColor: context.ownerColors.accent,
                    onPressed: () => Navigator.of(context).pop(),
                    label: strings.text('backToSales'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
