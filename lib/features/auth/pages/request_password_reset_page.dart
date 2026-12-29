import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../auth_scaffold.dart';

import '../../../shared/widgets/secondary_text_button.dart';

class RequestPasswordResetPage extends StatefulWidget {
  const RequestPasswordResetPage({super.key});

  @override
  State<RequestPasswordResetPage> createState() =>
      _RequestPasswordResetPageState();
}

class _RequestPasswordResetPageState extends State<RequestPasswordResetPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _linkSent = false;
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      await context.read<AuthRepository>().requestPasswordRecovery(
        email: _emailController.text.trim(),
      );
      if (mounted) setState(() => _linkSent = true);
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
      title: strings.text(_linkSent ? 'checkInbox' : 'forgotPasswordTitle'),
      caption: _linkSent
          ? strings.text('resetLinkSentDetail')
          : strings.text('resetDescription'),
      status: _linkSent ? Icons.mark_email_read_outlined : null,
      content: [
        if (!_linkSent) ...[
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                authFieldLabel(context, strings.text('email')),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.email],
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(
                      Icons.mail_outline_rounded,
                      size: 21,
                    ),
                    hintText: strings.text('resetEmailHint'),
                  ),
                  validator: (value) =>
                      value != null &&
                          RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                              .hasMatch(value.trim())
                      ? null
                      : strings.text('invalidEmail'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
        ],
        if (_error != null) ...[
          Text(
            strings.text(_error!),
            style: TextStyle(color: theme.colorScheme.error),
          ),
          const SizedBox(height: 8),
        ],
        if (_linkSent) ...[
          AuthAction(
            label: strings.text('backToSignIn'),
            onPressed: () => Navigator.of(context).pop(),
          ),
          Center(
            child: SecondaryTextButton(
              label: strings.text('requestNewLink'),
              onPressed: () => setState(() => _linkSent = false),
            ),
          ),
        ] else ...[
          AuthAction(
            label: strings.text('sendResetLink'),
            onPressed: _submit,
            isLoading: _isLoading,
          ),

          backToSignIn(context, () => Navigator.of(context).pop()),
        ],
      ],
    );
  }
}
