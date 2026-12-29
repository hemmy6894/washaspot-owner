import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/owner_app_bar.dart';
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
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('businessSettings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        children: [
          Text(
            strings.businessSubscriptionLabel(context),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          _SettingsLink(
            title: strings.text('subscriptionAndInvoices'),
            subtitle: strings.text('planRenewalPaymentHistory'),
            icon: Icons.receipt_long_outlined,
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(builder: (_) => const SubscriptionPage()),
            ),
          ),
          _SettingsLink(
            title: strings.locale.languageCode == 'sw'
                ? 'Malipo ya wateja'
                : 'Customer payments',
            subtitle: strings.locale.languageCode == 'sw'
                ? 'PalmPesa na vocha'
                : 'PalmPesa and vouchers',
            icon: Icons.account_balance_wallet_outlined,
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const CustomerPaymentsPage(),
              ),
            ),
          ),
          _SettingsLink(
            title: strings.text('businessBranding'),
            subtitle: strings.text('logoColorsGuestPortal'),
            icon: Icons.palette_outlined,
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const BusinessBrandingPage(),
              ),
            ),
          ),
          _SettingsLink(
            title: strings.text('peopleAndPermissions'),
            subtitle: strings.text('manageStaffAssignedAccess'),
            icon: Icons.people_outline_rounded,
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const RolesPermissionsPage(),
              ),
            ),
          ),
          _SettingsLink(
            title: strings.text('auditAndActivity'),
            subtitle: strings.text('readOnlySensitiveChanges'),
            icon: Icons.history_rounded,
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const AuditActivityPage(),
              ),
            ),
          ),
          _SettingsLink(
            title: strings.text('messageTemplates'),
            subtitle: strings.text('manageApprovedMessages'),
            icon: Icons.sms_outlined,
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const MessageTemplatesPage(),
              ),
            ),
          ),
          _SettingsLink(
            title: strings.text('integrationsAndApi'),
            subtitle: strings.text('approvedBusinessConnections'),
            icon: Icons.hub_outlined,
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(builder: (_) => const IntegrationsPage()),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsLink extends StatelessWidget {
  const _SettingsLink({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    ),
  );
}
