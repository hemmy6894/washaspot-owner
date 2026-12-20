import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';
import 'reset_password_page.dart';

class RequestPasswordResetPage extends StatefulWidget {
  const RequestPasswordResetPage({super.key});

  @override
  State<RequestPasswordResetPage> createState() => _RequestPasswordResetPageState();
}

class _RequestPasswordResetPageState extends State<RequestPasswordResetPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController(text: 'you@example.test');
  bool _linkSent = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() => _linkSent = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: OwnerAppBar(
        title: _linkSent ? strings.text('checkInbox') : strings.text('forgotPasswordTitle'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: _linkSent
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(strings.text('passwordRecovery'), style: theme.textTheme.titleLarge),
                                const SizedBox(height: 10),
                                Text(strings.text('resetLinkSentDetail'), style: theme.textTheme.bodyMedium),
                                const SizedBox(height: 24),
                                FilledButton.tonalIcon(
                                  onPressed: () => Navigator.of(context).push<void>(
                                    MaterialPageRoute<void>(builder: (_) => const ResetPasswordPage()),
                                  ),
                                  icon: const Icon(Icons.open_in_new_rounded),
                                  label: Text(strings.text('openResetLinkPreview')),
                                ),
                              ],
                            )
                          : Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 10),
                                  Text(strings.text('resetDescription'), style: theme.textTheme.bodyMedium),
                                  const SizedBox(height: 26),
                                  Text(strings.text('email'), style: theme.textTheme.labelLarge),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _emailController,
                                    keyboardType: TextInputType.emailAddress,
                                    autofillHints: const [AutofillHints.email],
                                    validator: (value) => value != null && value.contains('@')
                                        ? null
                                        : strings.text('invalidEmail'),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  if (_linkSent)
                    SecondaryTextButton(
                      label: strings.text('requestNewLink'),
                      onPressed: () => setState(() => _linkSent = false),
                    )
                  else
                    PrimaryButton(label: strings.text('sendResetLink'), onPressed: _submit),
                  Center(
                    child: SecondaryTextButton(
                      label: strings.text('backToSignIn'),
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
