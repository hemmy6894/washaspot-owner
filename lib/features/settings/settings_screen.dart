import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/app_controller.dart';
import '../../app/app_strings.dart';
import '../../shared/widgets/owner_app_bar.dart';
import '../../shared/widgets/notice_card.dart';
import '../../shared/widgets/primary_button.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final app = context.watch<AppController>();
    final theme = Theme.of(context);
    final options = <ThemeMode, String>{
      ThemeMode.system: strings.text('system'),
      ThemeMode.light: strings.text('light'),
      ThemeMode.dark: strings.text('dark'),
    };
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        children: [
          Text(strings.text('appearance'), style: theme.textTheme.titleMedium),
          const SizedBox(height: 7),
          Card(
            child: RadioGroup<ThemeMode>(
              groupValue: app.themeMode,
              onChanged: (value) {
                if (value != null) {
                  app.setThemeMode(value);
                }
              },
              child: Column(
                children: options.entries
                    .map(
                      (entry) => RadioListTile<ThemeMode>(
                        value: entry.key,
                        title: Text(entry.value),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          const SizedBox(height: 17),
          Text(strings.text('language'), style: theme.textTheme.titleMedium),
          const SizedBox(height: 7),
          Card(
            child: RadioGroup<String>(
              groupValue: app.languageCode,
              onChanged: (value) {
                if (value != null) {
                  app.setLanguageCode(value);
                }
              },
              child: Column(
                children: [
                  RadioListTile<String>(
                    value: 'en',
                    title: Text(strings.text('english')),
                  ),
                  RadioListTile<String>(
                    value: 'sw',
                    title: Text(strings.text('kiswahili')),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 15),
          NoticeCard(
            title: strings.text('fixtureMode'),
            message: strings.text('sampleData'),
            color: theme.colorScheme.secondary,
            surface: theme.colorScheme.surfaceContainerHighest,
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: strings.text('backToDashboard'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
