import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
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

    return Scaffold(
      appBar: OwnerAppBar(
        title: _linkSent
            ? strings.text('checkInbox')
            : strings.text('forgotPasswordTitle'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: _linkSent
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.text('passwordRecovery'),
                                  style: theme.textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 22),
                                NoticeCard(
                                  title: strings.text('checkForResetLink'),
                                  message: strings.text('resetLinkSentDetail'),
                                  color: theme.colorScheme.onSurface,
                                  surface: theme.colorScheme.surface,
                                  borderColor: theme.colorScheme.outline,
                                  icon: null,
                                  padding: const EdgeInsets.all(12),
                                ),
                                const SizedBox(height: 24),
                              ],
                            )
                          : Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 10),
                                  Text(
                                    strings.text('resetDescription'),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 26),
                                  Text(
                                    strings.text('email'),
                                    style: theme.textTheme.labelLarge,
                                  ),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _emailController,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.done,
                                    autofillHints: const [AutofillHints.email],
                                    onFieldSubmitted: (_) => _submit(),
                                    decoration: InputDecoration(
                                      hintText: strings.text('resetEmailHint'),
                                    ),
                                    validator: (value) =>
                                        value != null &&
                                            RegExp(
                                              r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                            ).hasMatch(value.trim())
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
                  if (_error != null) ...[
                    Text(
                      strings.text(_error!),
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (_linkSent) ...[
                    PrimaryButton(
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
                    PrimaryButton(
                      label: strings.text('sendResetLink'),
                      onPressed: _submit,
                      isLoading: _isLoading,
                    ),
                    Center(
                      child: SecondaryTextButton(
                        label: strings.text('backToSignIn'),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
