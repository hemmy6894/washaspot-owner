import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../app/app_strings.dart';
import '../../../app/entry_link_url.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';

class AcceptInvitationPage extends StatefulWidget {
  const AcceptInvitationPage({super.key, required this.token});

  final String? token;

  @override
  State<AcceptInvitationPage> createState() => _AcceptInvitationPageState();
}

class _AcceptInvitationPageState extends State<AcceptInvitationPage> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _existingAccount = false;
  bool _working = false;
  bool _accepted = false;
  String? _errorKey;

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _accept() async {
    if (_working || !(_formKey.currentState?.validate() ?? false)) return;
    final token = widget.token;
    if (token == null || token.isEmpty) {
      setState(() => _errorKey = 'invalidInvitationLink');
      return;
    }
    setState(() {
      _working = true;
      _errorKey = null;
    });
    try {
      await context.read<AuthRepository>().acceptInvitation(
        token: token,
        newPassword: _existingAccount ? null : _password.text,
      );
      await SystemNavigator.routeInformationUpdated(
        uri: ownerEntryRootUri(),
        replace: true,
      );
      if (mounted) setState(() => _accepted = true);
    } on OwnerRepositoryException catch (error) {
      if (mounted) setState(() => _errorKey = error.messageKey);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _goToSignIn() async {
    try {
      await context.read<AuthRepository>().signOut();
    } on OwnerRepositoryException {
      // The local token is cleared by signOut even if the server is offline.
    }
    await SystemNavigator.routeInformationUpdated(
      uri: ownerEntryRootUri(),
      replace: true,
    );
    if (mounted) context.read<AppController>().returnToSignInFromEntryLink();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('acceptInvitationTitle')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 18),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: _accepted
                            ? Text(
                                strings.text('invitationAcceptedHint'),
                                style: theme.textTheme.bodyLarge,
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.token == null ||
                                            widget.token!.isEmpty
                                        ? strings.text('invalidInvitationLink')
                                        : strings.text('acceptInvitationHint'),
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                  const SizedBox(height: 18),
                                  SwitchListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(
                                      strings.text('existingAccountQuestion'),
                                    ),
                                    value: _existingAccount,
                                    onChanged: (value) => setState(
                                      () => _existingAccount = value,
                                    ),
                                  ),
                                  if (!_existingAccount) ...[
                                    const SizedBox(height: 12),
                                    Text(strings.text('newPassword')),
                                    const SizedBox(height: 8),
                                    TextFormField(
                                      controller: _password,
                                      obscureText: true,
                                      validator: (value) =>
                                          value != null && value.length >= 12
                                          ? null
                                          : strings.text(
                                              'invitationPasswordLength',
                                            ),
                                    ),
                                    const SizedBox(height: 18),
                                    Text(strings.text('confirmPassword')),
                                    const SizedBox(height: 8),
                                    TextFormField(
                                      controller: _confirmation,
                                      obscureText: true,
                                      validator: (value) =>
                                          value == _password.text
                                          ? null
                                          : strings.text('passwordsMustMatch'),
                                    ),
                                  ],
                                ],
                              ),
                      ),
                    ),
                    if (_errorKey != null) ...[
                      Text(
                        strings.text(_errorKey!),
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (!_accepted)
                      PrimaryButton(
                        label: strings.text('acceptInvitationAction'),
                        isLoading: _working,
                        onPressed: widget.token == null ? null : _accept,
                      ),
                    SecondaryTextButton(
                      label: strings.text('backToSignIn'),
                      onPressed: _goToSignIn,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
