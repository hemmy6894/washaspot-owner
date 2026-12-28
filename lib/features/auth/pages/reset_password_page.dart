import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../app/app_strings.dart';
import '../../../app/entry_link_url.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';

class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key, required this.token});

  final String? token;

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();
  bool _passwordUpdated = false;
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _error;

  Future<void> _returnToSignIn() async {
    try {
      await context.read<AuthRepository>().signOut();
    } on OwnerRepositoryException {
      // A completed reset revokes old tokens; signOut clears local storage.
    }
    await SystemNavigator.routeInformationUpdated(
      uri: ownerEntryRootUri(),
      replace: true,
    );
    if (mounted) context.read<AppController>().returnToSignInFromEntryLink();
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isLoading || !(_formKey.currentState?.validate() ?? false)) return;
    final token = widget.token;
    if (token == null || token.isEmpty) {
      setState(() => _error = 'invalidRecoveryLink');
      return;
    }
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      await context.read<AuthRepository>().completePasswordRecovery(
        token: token,
        newPassword: _passwordController.text,
        confirmation: _confirmationController.text,
      );
      if (mounted) setState(() => _passwordUpdated = true);
    } on OwnerRepositoryException catch (error) {
      if (mounted) setState(() => _error = error.messageKey);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: OwnerAppBar(
        title: _passwordUpdated
            ? strings.text('passwordUpdated')
            : strings.text('setNewPassword'),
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
                                Text(
                                  strings.text('passwordChangedDetail'),
                                  style: theme.textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  strings.text(
                                    'emailVerificationStillRequired',
                                  ),
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            )
                          : Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 10),
                                  Text(
                                    strings.text(
                                      widget.token == null ||
                                              widget.token!.isEmpty
                                          ? 'invalidRecoveryLink'
                                          : 'validResetLinkHint',
                                    ),
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                  const SizedBox(height: 25),
                                  Text(
                                    strings.text('newPassword'),
                                    style: theme.textTheme.labelLarge,
                                  ),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    enabled:
                                        widget.token != null &&
                                        widget.token!.isNotEmpty,
                                    controller: _passwordController,
                                    obscureText: _obscurePassword,
                                    decoration: InputDecoration(
                                      suffixIcon: IconButton(
                                        tooltip: strings.text(
                                          _obscurePassword
                                              ? 'showPassword'
                                              : 'hidePassword',
                                        ),
                                        onPressed: () => setState(
                                          () => _obscurePassword =
                                              !_obscurePassword,
                                        ),
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                        ),
                                      ),
                                    ),
                                    validator: (value) =>
                                        value != null && value.length >= 8
                                        ? null
                                        : strings.text('passwordMinLength'),
                                  ),
                                  const SizedBox(height: 18),
                                  Text(
                                    strings.text('confirmPassword'),
                                    style: theme.textTheme.labelLarge,
                                  ),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    enabled:
                                        widget.token != null &&
                                        widget.token!.isNotEmpty,
                                    controller: _confirmationController,
                                    obscureText: _obscurePassword,
                                    validator: (value) =>
                                        value == _passwordController.text
                                        ? null
                                        : strings.text('passwordsMustMatch'),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                  if (_error != null) ...[
                    Text(
                      strings.text(_error!),
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                    const SizedBox(height: 8),
                  ],
                  const Divider(),
                  const SizedBox(height: 8),
                  if (_passwordUpdated)
                    PrimaryButton(
                      label: strings.text('backToSignIn'),
                      onPressed: _returnToSignIn,
                    )
                  else
                    PrimaryButton(
                      label: _isLoading
                          ? strings.text('loading')
                          : strings.text('saveNewPassword'),
                      onPressed: _isLoading ? null : _save,
                    ),
                  if (!_passwordUpdated)
                    Center(
                      child: SecondaryTextButton(
                        label: strings.text('requestNewLink'),
                        onPressed: _returnToSignIn,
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
