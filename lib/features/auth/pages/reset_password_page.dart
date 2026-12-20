import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';

class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();
  bool _passwordUpdated = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  void _save() {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() => _passwordUpdated = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: OwnerAppBar(
        title: _passwordUpdated ? strings.text('passwordUpdated') : strings.text('setNewPassword'),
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
                      child: _passwordUpdated
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(strings.text('passwordChangedDetail'), style: theme.textTheme.bodyMedium),
                                const SizedBox(height: 12),
                                Text(strings.text('emailVerificationStillRequired'), style: theme.textTheme.bodySmall),
                              ],
                            )
                          : Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 10),
                                  Text(strings.text('validResetLinkHint'), style: theme.textTheme.bodyMedium),
                                  const SizedBox(height: 25),
                                  Text(strings.text('newPassword'), style: theme.textTheme.labelLarge),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _passwordController,
                                    obscureText: _obscurePassword,
                                    decoration: InputDecoration(
                                      suffixIcon: IconButton(
                                        tooltip: strings.text(_obscurePassword ? 'showPassword' : 'hidePassword'),
                                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                        icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                      ),
                                    ),
                                    validator: (value) => value != null && value.length >= 8
                                        ? null
                                        : strings.text('passwordMinLength'),
                                  ),
                                  const SizedBox(height: 18),
                                  Text(strings.text('confirmPassword'), style: theme.textTheme.labelLarge),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _confirmationController,
                                    obscureText: _obscurePassword,
                                    validator: (value) => value == _passwordController.text
                                        ? null
                                        : strings.text('passwordsMustMatch'),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  if (_passwordUpdated)
                    PrimaryButton(
                      label: strings.text('backToSignIn'),
                      onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
                    )
                  else
                    PrimaryButton(label: strings.text('saveNewPassword'), onPressed: _save),
                  if (!_passwordUpdated)
                    Center(
                      child: SecondaryTextButton(
                        label: strings.text('requestNewLink'),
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
