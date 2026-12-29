import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../settings_layout.dart';
import 'business_settings_page.dart';
import 'audit_activity_page.dart';
import '../settings_screen.dart';
import 'message_templates_page.dart';
import 'roles_permissions_page.dart';
import '../../subscription/pages/subscription_page.dart';

class OwnerSettingsPage extends StatefulWidget {
  const OwnerSettingsPage({super.key});
  @override
  State<OwnerSettingsPage> createState() => _OwnerSettingsPageState();
}

class _OwnerSettingsPageState extends State<OwnerSettingsPage> {
  bool _busy = false;
  Future<void> _exit() async {
    if (_busy) return;
    setState(() => _busy = true);
    final app = context.read<AppController>();
    var failed = false;
    try {
      await context.read<AuthRepository>().signOut();
    } catch (_) {
      failed = true;
    }
    if (!mounted) return;
    if (failed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            app.languageCode == 'sw'
                ? 'Kuondoka hakujathibitishwa.'
                : 'Sign-out was not confirmed.',
          ),
        ),
      );
    }
    app.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final u = SettingsLayout(context);
    final roles = u.profile?.roles ?? [];
    return Material(
      type: MaterialType.transparency,
      child: u.heroPage(
        u.settings,
        roles.isEmpty
            ? u.l('Workspace', 'Akaunti')
            : roles.map(u.role).join(' · '),
        [
          u.summary(Icons.storefront_outlined, u.brand, u.profile?.email ?? ''),
          u.gap(18),
          u.h(u.l('Workspace', 'Akaunti')),
          u.gap(10),
          u.group([
            u.link(
              Icons.business_center_outlined,
              u.business,
              const BusinessSettingsPage(),
            ),
            if (u.canManage)
              u.link(
                Icons.receipt_long_outlined,
                u.subscription,
                const SubscriptionPage(),
              ),
            if (u.canManage)
              u.link(
                Icons.people_outline_rounded,
                u.roles,
                const RolesPermissionsPage(),
              ),
            if (u.showNetworkTools)
              u.link(
                Icons.history_rounded,
                u.activity,
                const AuditActivityPage(),
              ),
            if (u.canManage)
              u.link(
                Icons.forum_outlined,
                u.messages,
                const MessageTemplatesPage(),
              ),
          ]),
          u.gap(16),
          u.group([
            u.link(Icons.tune_rounded, u.look, const SettingsScreen()),
            if (_busy)
              const LinearProgressIndicator()
            else
              u.tap(u.menu(Icons.logout_rounded, u.signout, red: true), _exit),
          ]),
        ],
        action: () => u.open(const SettingsScreen()),
        label: u.look,
      ),
    );
  }
}
