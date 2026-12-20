import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';

class AddLocationPage extends StatefulWidget {
  const AddLocationPage({super.key});

  @override
  State<AddLocationPage> createState() => _AddLocationPageState();
}

class _AddLocationPageState extends State<AddLocationPage> {
  final _nameController = TextEditingController();
  final _wifiNameController = TextEditingController();
  String _timezone = 'Africa/Dar_es_Salaam';

  @override
  void dispose() {
    _nameController.dispose();
    _wifiNameController.dispose();
    super.dispose();
  }

  void _save() {
    if (_nameController.text.trim().isNotEmpty && _wifiNameController.text.trim().isNotEmpty) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('addLocation')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(strings.text('setUpSiteDescription'), style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 20),
                  Text(strings.text('locationName'), style: theme.textTheme.labelLarge),
                  const SizedBox(height: 7),
                  TextField(controller: _nameController, textCapitalization: TextCapitalization.words, decoration: InputDecoration(hintText: strings.text('newVenue'))),
                  const SizedBox(height: 17),
                  Text(strings.text('timeZone'), style: theme.textTheme.labelLarge),
                  const SizedBox(height: 7),
                  DropdownButtonFormField<String>(
                    initialValue: _timezone,
                    isExpanded: true,
                    items: const [DropdownMenuItem(value: 'Africa/Dar_es_Salaam', child: Text('Africa/Dar_es_Salaam')), DropdownMenuItem(value: 'Africa/Nairobi', child: Text('Africa/Nairobi')), DropdownMenuItem(value: 'Africa/Kampala', child: Text('Africa/Kampala'))],
                    onChanged: (value) { if (value != null) setState(() => _timezone = value); },
                  ),
                  const SizedBox(height: 17),
                  Text(strings.text('guestWifiName'), style: theme.textTheme.labelLarge),
                  const SizedBox(height: 7),
                  TextField(controller: _wifiNameController, decoration: InputDecoration(hintText: strings.text('venueWifi'))),
                  const Spacer(),
                  const Divider(),
                  const SizedBox(height: 8),
                  PrimaryButton(label: strings.text('saveLocation'), onPressed: _save),
                  Center(child: SecondaryTextButton(label: strings.text('cancel'), onPressed: () => Navigator.of(context).pop())),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
