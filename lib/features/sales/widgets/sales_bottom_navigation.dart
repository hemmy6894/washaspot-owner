import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../shared/widgets/owner_bottom_navigation.dart';

class SalesBottomNavigation extends StatelessWidget {
  const SalesBottomNavigation({super.key});

  @override
  Widget build(BuildContext context) {
    return OwnerBottomNavigation(
      selectedIndex: 3,
      hasAccess: context.watch<AppController>().hasSubscriptionAccess,
      onDestinationSelected: (index) {
        final app = context.read<AppController>();
        Navigator.of(context).popUntil((route) => route.isFirst);
        app.requestTab(index);
      },
    );
  }
}
