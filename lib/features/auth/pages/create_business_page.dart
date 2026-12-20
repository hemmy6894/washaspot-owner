import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';

class CreateBusinessPage extends StatefulWidget {
  const CreateBusinessPage({super.key});

  @override
  State<CreateBusinessPage> createState() => _CreateBusinessPageState();
}

class _CreateBusinessPageState extends State<CreateBusinessPage> {
  final _formKey = GlobalKey<FormState>();
  final _businessNameController = TextEditingController(text: 'Demo Networks');
  String _countryAndTimezone = 'Tanzania · East Africa Time';
  bool _requestSubmitted = false;

  @override
  void dispose() {
    _businessNameController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() => _requestSubmitted = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('createYourBusiness')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 12),
                            Text(strings.text('multipleLocationsHint'), style: theme.textTheme.bodySmall),
                            const SizedBox(height: 26),
                            Text(strings.text('businessName'), style: theme.textTheme.labelLarge),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _businessNameController,
                              textCapitalization: TextCapitalization.words,
                              validator: (value) => value == null || value.trim().isEmpty
                                  ? strings.text('businessNameRequired')
                                  : null,
                            ),
                            const SizedBox(height: 18),
                            Text(strings.text('countryAndTimezone'), style: theme.textTheme.labelLarge),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              initialValue: _countryAndTimezone,
                              isExpanded: true,
                              decoration: const InputDecoration(),
                              items: [
                                DropdownMenuItem(value: 'Tanzania · East Africa Time', child: Text(strings.text('tanzaniaEAT'))),
                                DropdownMenuItem(value: 'Kenya · East Africa Time', child: Text(strings.text('kenyaEAT'))),
                                DropdownMenuItem(value: 'Uganda · East Africa Time', child: Text(strings.text('ugandaEAT'))),
                              ],
                              onChanged: (value) {
                                if (value != null) setState(() => _countryAndTimezone = value);
                              },
                            ),
                            if (_requestSubmitted) ...[
                              const SizedBox(height: 20),
                              Text(strings.text('businessRequestPreview'), style: theme.textTheme.bodyMedium),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  PrimaryButton(
                    label: strings.text('createBusinessAction'),
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 3),
                  Center(
                    child: SecondaryTextButton(
                      label: strings.text('alreadyRegisteredSignIn'),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
