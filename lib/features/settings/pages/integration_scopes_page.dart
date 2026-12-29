import 'package:material_ui/material_ui.dart';

import 'package:provider/provider.dart';

import '../settings_layout.dart';
import 'audit_event_detail_page.dart';

import 'customer_payments_page.dart';

bool integrationReady(RecordData row) =>
    switch (row['guest_status'] ?? row['status']) {
      'ACTIVE' || 'READY' => true,
      _ => false,
    };

class IntegrationScopesPage extends StatefulWidget {
  const IntegrationScopesPage({super.key, required this.integration});
  final RecordData integration;
  @override
  State<IntegrationScopesPage> createState() => _Scopes();
}

class _Scopes extends State<IntegrationScopesPage> {
  Future<List<RecordData>>? events;

  void refresh() => setState(() => events = null);

  Widget activity(SettingsLayout u, RecordData row) {
    final time = AuditEventDetailPage.dateOf(row);
    final (icon, title) = AuditEventDetailPage.label(
      u,
      row['action']?.toString() ?? '',
    );
    return u.item(
      icon,
      title,
      '${AuditEventDetailPage.day(u, row, time)} · ${u.time(time)}',
      arrow: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final u = SettingsLayout(context);
    final integration = widget.integration;
    final id = integration['integration_id'];
    final name = integration['name']?.toString() ?? u.unavailable;
    final scopes = settingStrings(integration['scopes']);
    return u.page(
      name,
      [
        u.summary(
          Icons.account_balance_wallet_outlined,
          name,
          name == 'PalmPesa' ? u.customer : u.links,
          state: u.status(
            (integration['guest_status'] ?? integration['status'])?.toString(),
          ),
          level: integrationReady(integration) ? 0 : 1,
        ),
        if (name == 'PalmPesa' && integrationReady(integration)) ...[
          u.gap(12),
          u.note(
            Icons.receipt_long_outlined,
            switch (integration['payment_confirmed']) {
              true => u.l('Payment confirmed', 'Malipo yamethibitishwa'),
              false => u.l(
                'Awaiting first payment',
                'Inasubiri malipo ya kwanza',
              ),
              _ => u.l(
                'Payment history unavailable',
                'Historia ya malipo haipatikani',
              ),
            },
          ),
        ],
        u.gap(22),
        u.h(u.l('Assigned access', 'Ruhusa alizopewa')),
        u.gap(11),
        if (scopes.isEmpty)
          u.note(Icons.shield_outlined, u.empty)
        else
          u.group([
            for (final code in scopes)
              switch (code) {
                'guest.payments.request' => u.item(
                  Icons.payments_outlined,
                  u.l('Payment requests', 'Maombi ya malipo'),
                  u.customer,
                  arrow: false,
                ),
                'guest.payments.status' => u.item(
                  Icons.receipt_long_outlined,
                  u.l('Payment status', 'Hali ya malipo'),
                  u.l('Read only', 'Kusoma tu'),
                  arrow: false,
                ),
                _ => u.item(Icons.shield_outlined, code, u.links, arrow: false),
              },
          ]),
        if (name != 'PalmPesa') ...[
          u.gap(19),
          u.note(
            Icons.lock_outline_rounded,
            u.l(
              'Credential value is not displayed.',
              'Taarifa za siri hazionyeshwi.',
            ),
          ),
        ],
        u.gap(22),
        u.lane([
          Expanded(child: u.h(u.activity)),
          if (id is String && id.isNotEmpty) u.refreshButton(refresh),
        ]),
        u.gap(10),
        if (id is! String || id.isEmpty)
          u.note(Icons.history_rounded, u.unavailable)
        else
          FutureBuilder<List<RecordData>>(
            future: events ??= context
                .read<OwnerSettingsRepository>()
                .fetchIntegrationActivity(
                  recordType: name == 'PalmPesa'
                      ? 'guest_gateway'
                      : 'integration',
                  recordId: id,
                ),
            builder: (_, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const LinearProgressIndicator();
              }
              if (!snapshot.hasData) {
                return u.failure(snapshot.error, retryAction: refresh);
              }
              final rows = snapshot.requireData;
              if (rows.isEmpty) return u.note(Icons.history_rounded, u.empty);
              return u.group([for (final row in rows) activity(u, row)]);
            },
          ),
      ],
      actions: [
        if (name == 'PalmPesa' && u.showNetworkTools)
          u.secondary(
            u.customer,
            onPressed: () async {
              await u.open(const CustomerPaymentsPage());
              if (context.mounted) Navigator.pop(context);
            },
          ),
      ],
    );
  }
}
