import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'settings_layout.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final u = SettingsLayout(context);
    return u.page(u.look, [
      u.h(u.l('Appearance', 'Mwonekano')),
      u.gap(11),
      u.group([
        for (final (mode, icon, label) in [
          (
            ThemeMode.system,
            Icons.brightness_auto_outlined,
            u.l('Use device settings', 'Fuata kifaa'),
          ),
          (ThemeMode.light, Icons.light_mode_outlined, u.l('Light', 'Angavu')),
          (ThemeMode.dark, Icons.dark_mode_outlined, u.l('Dark', 'Giza')),
        ])
          u.tap(
            Semantics(
              checked: app.themeMode == mode,
              child: u.choice(icon, label, app.themeMode == mode),
            ),
            () => app.setThemeMode(mode),
          ),
      ]),
      u.gap(24),
      u.h(u.l('Language', 'Lugha')),
      u.gap(11),
      u.group([
        for (final (lang, icon, label) in [
          ('en', Icons.language_rounded, 'English'),
          ('sw', Icons.translate_rounded, 'Kiswahili'),
        ])
          u.tap(
            Semantics(
              checked: app.languageCode == lang,
              child: u.choice(icon, label, app.languageCode == lang),
            ),
            () => app.setLanguageCode(lang),
          ),
      ]),
      u.gap(20),
      u.note(
        Icons.check_circle_outline_rounded,
        u.l('Changes apply immediately.', 'Mabadiliko yanaanza mara moja.'),
      ),
    ]);
  }
}
