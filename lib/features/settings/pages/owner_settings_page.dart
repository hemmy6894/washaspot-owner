import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../app/app_controller.dart';
import '../../../shared/widgets/brand_header.dart';
import 'business_settings_page.dart';
import '../settings_screen.dart';
import 'message_templates_page.dart';
import 'roles_permissions_page.dart';
import '../../subscription/pages/subscription_page.dart';

class OwnerSettingsPage extends StatelessWidget {
  const OwnerSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final app = context.watch<AppController>();
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
        children: [
          const BrandHeader(),
          const SizedBox(height: 20),
          Text(strings.text('more'), style: Theme.of(context).textTheme.headlineMedium),
          Text(strings.text('manageBusinessTeamIntegrations'), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 15),
          _SettingsGroup(title: strings.text('business'), subtitle: strings.text('businessSettingsSummary'), icon: Icons.business_outlined, onTap: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const BusinessSettingsPage()))),
          _SettingsGroup(title: strings.text('subscription'), subtitle: strings.text('planRenewalPaymentHistory'), icon: Icons.receipt_long_outlined, onTap: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const SubscriptionPage()))),
          _SettingsGroup(title: strings.text('peopleAndControls'), subtitle: strings.text('rolesPermissionsAudit'), icon: Icons.admin_panel_settings_outlined, onTap: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const RolesPermissionsPage()))),
          _SettingsGroup(title: strings.text('communicationAndData'), subtitle: strings.text('templatesIntegrationsReporting'), icon: Icons.forum_outlined, onTap: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const MessageTemplatesPage()))),
          const SizedBox(height: 10),
          OutlinedButton.icon(onPressed: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const SettingsScreen())), icon: const Icon(Icons.tune_rounded), label: Text(strings.text('appearanceAndLanguage'))),
          const SizedBox(height: 12),
          Text(strings.text('previewStates'), style: Theme.of(context).textTheme.titleSmall),
          TextButton(onPressed: () => context.read<AppController>().previewSetup(false), child: Text(strings.text('previewFirstTime'))),
          TextButton(onPressed: () => context.read<AppController>().previewExpiredAccess(true), child: Text(strings.text('previewExpired'))),
          if (app.isSubscriptionExpired)
            TextButton(onPressed: () => context.read<AppController>().previewExpiredAccess(false), child: Text(strings.text('previewNormal'))),
        ],
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.title, required this.subtitle, required this.icon, required this.onTap});
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(child: ListTile(leading: Icon(icon), title: Text(title), subtitle: Text(subtitle), trailing: const Icon(Icons.chevron_right_rounded), onTap: onTap));
}
