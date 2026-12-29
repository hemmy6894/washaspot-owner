import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../app/app_strings.dart';
import '../../../app/entry_link_url.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/secondary_text_button.dart';
import '../auth_scaffold.dart';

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

    return AuthScaffold(
      title: strings.text(
        _passwordUpdated ? 'passwordUpdated' : 'setNewPassword',
      ),
      caption: _passwordUpdated
          ? strings.text('passwordChangedDetail')
          : widget.token == null || widget.token!.isEmpty
          ? strings.text('invalidRecoveryLink')
          : strings.text('passwordMinLength'),
      status: _passwordUpdated ? Icons.check_rounded : null,
      content: [
        if (!_passwordUpdated)
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                authFieldLabel(context, strings.text('newPassword')),
                TextFormField(
                  enabled: widget.token != null && widget.token!.isNotEmpty,
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(
                      Icons.lock_outline_rounded,
                      size: 21,
                    ),
                    hintText: strings.text('enterPassword'),
                    suffixIcon: IconButton(
                      tooltip: strings.text(
                        _obscurePassword ? 'showPassword' : 'hidePassword',
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (value) => value != null && value.length >= 8
                      ? null
                      : strings.text('passwordMinLength'),
                ),
                const SizedBox(height: 18),

                authFieldLabel(context, strings.text('confirmPassword')),
                TextFormField(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(
                      Icons.lock_outline_rounded,
                      size: 21,
                    ),
                    hintText: strings.text('confirmPasswordHint'),
                  ),
                  enabled: widget.token != null && widget.token!.isNotEmpty,
                  controller: _confirmationController,
                  obscureText: _obscurePassword,
                  validator: (value) => value == _passwordController.text
                      ? null
                      : strings.text('passwordsMustMatch'),
                ),

                const SizedBox(height: 23),
              ],
            ),
          ),
        if (_error != null) ...[
          Text(
            strings.text(_error!),
            style: TextStyle(color: theme.colorScheme.error),
          ),
          const SizedBox(height: 8),
        ],
        if (_passwordUpdated)
          AuthAction(
            label: strings.text('backToSignIn'),
            onPressed: _returnToSignIn,
          )
        else
          AuthAction(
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
    );
  }
}
