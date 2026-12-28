import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';
import 'sign_in_page.dart';

class CreateBusinessPage extends StatefulWidget {
  const CreateBusinessPage({super.key});

  @override
  State<CreateBusinessPage> createState() => _CreateBusinessPageState();
}

class _CreateBusinessPageState extends State<CreateBusinessPage> {
  final _formKey = GlobalKey<FormState>();
  final _businessNameController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String _countryCode = 'TZ';
  String _timeZone = 'Africa/Dar_es_Salaam';
  String _idempotencyKey = _newIdempotencyKey();
  bool _isSubmitting = false;
  BusinessRegistrationResult? _result;
  String? _errorMessageKey;

  @override
  void dispose() {
    _businessNameController.dispose();
    _ownerNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  static String _newIdempotencyKey() =>
      'owner-registration-${DateTime.now().microsecondsSinceEpoch}';

  void _inputChanged(String _) {
    if (_result == null && !_isSubmitting) {
      _idempotencyKey = _newIdempotencyKey();
    }
  }

  Future<void> _submit() async {
    if (_result != null) {
      _redirectToSignIn();
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorMessageKey = null;
    });
    try {
      final result = await context.read<AuthRepository>().registerBusiness(
        businessName: _businessNameController.text.trim(),
        ownerName: _ownerNameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        countryCode: _countryCode,
        timeZone: _timeZone,
        idempotencyKey: _idempotencyKey,
      );
      if (mounted) {
        setState(() => _result = result);
        _redirectToSignIn();
      }
    } on OwnerRepositoryException catch (error) {
      if (mounted) {
        setState(() => _errorMessageKey = error.messageKey);
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _redirectToSignIn() {
    final result = _result;
    if (result == null) {
      return;
    }
    Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            SignInPage(registrationSucceeded: true, initialEmail: result.email),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final hasResult = _result != null;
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
                            Text(
                              strings.text('multipleLocationsHint'),
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 24),
                            _fieldLabel(context, strings.text('businessName')),
                            TextFormField(
                              controller: _businessNameController,
                              textCapitalization: TextCapitalization.words,
                              onChanged: _inputChanged,
                              enabled: !hasResult,
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                  ? strings.text('businessNameRequired')
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            _fieldLabel(context, strings.text('ownerName')),
                            TextFormField(
                              controller: _ownerNameController,
                              textCapitalization: TextCapitalization.words,
                              onChanged: _inputChanged,
                              enabled: !hasResult,
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                  ? strings.text('ownerNameRequired')
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            _fieldLabel(context, strings.text('email')),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.email],
                              onChanged: _inputChanged,
                              enabled: !hasResult,
                              validator: (value) =>
                                  value != null &&
                                      value.contains('@') &&
                                      !value.startsWith('@')
                                  ? null
                                  : strings.text('invalidEmail'),
                            ),
                            const SizedBox(height: 16),
                            _fieldLabel(context, strings.text('password')),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: true,
                              autofillHints: const [AutofillHints.newPassword],
                              onChanged: _inputChanged,
                              enabled: !hasResult,
                              validator: (value) =>
                                  value != null && value.length >= 12
                                  ? null
                                  : strings.text(
                                      'registrationPasswordRequired',
                                    ),
                            ),
                            const SizedBox(height: 16),
                            _fieldLabel(
                              context,
                              strings.text('countryAndTimezone'),
                            ),
                            DropdownButtonFormField<String>(
                              initialValue: '$_countryCode|$_timeZone',
                              isExpanded: true,
                              decoration: const InputDecoration(),
                              items: [
                                DropdownMenuItem(
                                  value: 'TZ|Africa/Dar_es_Salaam',
                                  child: Text(strings.text('tanzaniaEAT')),
                                ),
                                DropdownMenuItem(
                                  value: 'KE|Africa/Nairobi',
                                  child: Text(strings.text('kenyaEAT')),
                                ),
                                DropdownMenuItem(
                                  value: 'UG|Africa/Kampala',
                                  child: Text(strings.text('ugandaEAT')),
                                ),
                              ],
                              onChanged: hasResult
                                  ? null
                                  : (value) {
                                      if (value == null) {
                                        return;
                                      }
                                      final parts = value.split('|');
                                      setState(() {
                                        _countryCode = parts[0];
                                        _timeZone = parts[1];
                                        _inputChanged(value);
                                      });
                                    },
                            ),
                            if (_errorMessageKey case final messageKey?) ...[
                              const SizedBox(height: 16),
                              Text(
                                strings.text(messageKey),
                                style: TextStyle(
                                  color: theme.colorScheme.error,
                                ),
                              ),
                            ],
                            if (_result case final result?) ...[
                              const SizedBox(height: 18),
                              NoticeCard(
                                title: strings.text('registrationPendingTitle'),
                                message: strings.text('registrationVerifyBody'),
                                icon: Icons.schedule_rounded,
                                color: context.ownerColors.warning,
                                surface: context.ownerColors.warningSurface,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                strings.text('registrationInvoice', {
                                  'invoice': result.invoiceId,
                                }),
                                style: theme.textTheme.bodySmall,
                              ),
                              Text(
                                '${result.currency} ${result.priceAmount}',
                                style: theme.textTheme.titleMedium,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  PrimaryButton(
                    label: strings.text(
                      hasResult
                          ? 'verifyEmailToContinue'
                          : 'createBusinessAction',
                    ),
                    onPressed: _submit,
                    isLoading: _isSubmitting,
                    enabled: !_isSubmitting,
                  ),
                  const SizedBox(height: 3),
                  if (!hasResult)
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

  Widget _fieldLabel(BuildContext context, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(value, style: Theme.of(context).textTheme.labelLarge),
  );
}
