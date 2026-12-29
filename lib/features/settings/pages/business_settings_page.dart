import 'package:material_ui/material_ui.dart';

import '../settings_layout.dart';
import 'audit_activity_page.dart';
import 'business_branding_page.dart';
import 'integrations_page.dart';
import 'customer_payments_page.dart';
import 'message_templates_page.dart';
import 'roles_permissions_page.dart';
import '../../subscription/pages/subscription_page.dart';

class BusinessSettingsPage extends StatelessWidget {
  const BusinessSettingsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final u = SettingsLayout(context);
    return u.page(u.business, [
      u.summary(Icons.storefront_outlined, u.brand, u.profile?.email ?? ''),
      if (u.profile?.timezone != null || u.profile?.countryCode != null) ...[
        u.gap(12),
        u.group([
          if (u.profile?.countryCode case final String country)
            u.detail(
              u.l('Country', 'Nchi'),
              country == 'TZ' ? 'Tanzania' : country,
            ),
          if (u.profile?.timezone case final String zone)
            u.detail(
              u.l('Time zone', 'Saa za eneo'),
              zone.replaceAll('_', ' '),
            ),
        ]),
      ],
      if (u.canManage) ...[
        u.gap(22),
        u.h(u.l('Payments', 'Malipo')),
        u.gap(11),
        u.group([
          u.link(
            Icons.account_balance_wallet_outlined,
            u.customer,
            const CustomerPaymentsPage(),
            sub: 'PalmPesa · ${u.l("Vouchers", "Vocha")}',
          ),
          u.link(
            Icons.receipt_long_outlined,
            u.l('Subscription and invoices', 'Usajili na ankara'),
            const SubscriptionPage(),
          ),
        ]),
      ],
      if (u.showNetworkTools) ...[
        u.gap(22),
        u.h(u.l('Customer experience', 'Huduma kwa wateja')),
        u.gap(11),
        u.group([
          u.link(
            Icons.palette_outlined,
            u.branding,
            const BusinessBrandingPage(),
          ),
          if (u.canManage)
            u.link(
              Icons.chat_bubble_outline_rounded,
              u.messages,
              const MessageTemplatesPage(),
            ),
        ]),
        u.gap(22),
        u.h(u.l('Access and activity', 'Ruhusa na shughuli')),
        u.gap(11),
        u.group([
          if (u.canManage)
            u.link(
              Icons.people_outline_rounded,
              u.roles,
              const RolesPermissionsPage(),
            ),
          u.link(Icons.history_rounded, u.activity, const AuditActivityPage()),
          u.link(Icons.hub_outlined, u.links, const IntegrationsPage()),
        ]),
      ],
    ]);
  }
}
