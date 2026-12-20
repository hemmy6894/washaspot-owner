import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../auth_controller.dart';
import '../../../shared/widgets/brand_header.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';
import 'create_business_page.dart';
import 'request_password_reset_page.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController(text: 'owner@example.test');
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  SignInChallenge? _challenge;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final challenge = await context.read<SignInController>().submit(
      _emailController.text.trim(),
      _passwordController.text,
    );
    if (challenge != null && mounted) {
      setState(() => _challenge = challenge);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final signInController = context.watch<SignInController>();

    if (_challenge case final challenge?) {
      return _EmailCodeState(
        challenge: challenge,
        onBack: () => setState(() => _challenge = null),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
              child: Column(
                children: [
                  BrandHeader(
                    trailing: CircleAvatar(
                      radius: 19,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                      child: Text(
                        'DN',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      strings.text('signIn'),
                                      style: theme.textTheme.headlineMedium,
                                    ),
                                    const SizedBox(height: 7),
                                    Text(
                                      strings.text('signInDescription'),
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                    const SizedBox(height: 22),
                                    Text(
                                      strings.text('email'),
                                      style: theme.textTheme.labelLarge,
                                    ),
                                    const SizedBox(height: 8),
                                    TextFormField(
                                      controller: _emailController,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      autofillHints: const [
                                        AutofillHints.username,
                                        AutofillHints.email,
                                      ],
                                      decoration: InputDecoration(
                                        hintText: strings.text('enterEmail'),
                                      ),
                                      validator: (value) =>
                                          value != null &&
                                              value.contains('@') &&
                                              !value.startsWith('@')
                                          ? null
                                          : strings.text('invalidEmail'),
                                    ),
                                    const SizedBox(height: 19),
                                    Text(
                                      strings.text('password'),
                                      style: theme.textTheme.labelLarge,
                                    ),
                                    const SizedBox(height: 8),
                                    TextFormField(
                                      controller: _passwordController,
                                      obscureText: _obscurePassword,
                                      textInputAction: TextInputAction.done,
                                      autofillHints: const [
                                        AutofillHints.password,
                                      ],
                                      onFieldSubmitted: (_) => _submit(),
                                      decoration: InputDecoration(
                                        hintText: strings.text('enterPassword'),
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
                                          value == null || value.isEmpty
                                          ? strings.text('passwordRequired')
                                          : null,
                                    ),
                                    if (signInController.errorMessage
                                        case final messageKey?) ...[
                                      const SizedBox(height: 14),
                                      Text(
                                        strings.text(messageKey),
                                        style: TextStyle(
                                          color: theme.colorScheme.error,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                Column(
                                  children: [
                                    PrimaryButton(
                                      label: strings.text('signIn'),
                                      onPressed: _submit,
                                      isLoading: signInController.isLoading,
                                    ),
                                    const SizedBox(height: 10),
                                    Center(
                                      child: SecondaryTextButton(
                                        label: strings.text('createBusiness'),
                                        onPressed: () => Navigator.of(context)
                                            .push<void>(
                                              MaterialPageRoute<void>(
                                                builder: (_) =>
                                                    const CreateBusinessPage(),
                                              ),
                                            ),
                                      ),
                                    ),
                                    Center(
                                      child: SecondaryTextButton(
                                        label: strings.text('forgotPassword'),
                                        onPressed: () => Navigator.of(context)
                                            .push<void>(
                                              MaterialPageRoute<void>(
                                                builder: (_) =>
                                                    const RequestPasswordResetPage(),
                                              ),
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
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

class _EmailCodeState extends StatefulWidget {
  const _EmailCodeState({required this.challenge, required this.onBack});

  final SignInChallenge challenge;
  final VoidCallback onBack;

  @override
  State<_EmailCodeState> createState() => _EmailCodeStateState();
}

class _EmailCodeStateState extends State<_EmailCodeState> {
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _verify(MfaController controller) async {
    if (_codeController.text.length != 6) {
      return;
    }
    final profile = await controller.verify(
      widget.challenge,
      _codeController.text,
    );
    if (profile != null && mounted) {
      context.read<AppController>().signIn(profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return ChangeNotifierProvider(
      create: (context) => MfaController(context.read<AuthRepository>()),
      child: Consumer<MfaController>(
        builder: (context, controller, _) {
          return Scaffold(
            appBar: OwnerAppBar(title: strings.text('verifyTitle')),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.text('sentTo', {
                            'email': widget.challenge.maskedEmail,
                          }),
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 28),
                        Text(
                          strings.text('sixDigitCode'),
                          style: theme.textTheme.labelLarge,
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _codeController,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.oneTimeCode],
                          maxLength: 6,
                          onChanged: (_) => setState(() {}),
                          onSubmitted: (_) => _verify(controller),
                          decoration: const InputDecoration(
                            counterText: '',
                            hintText: '123456',
                          ),
                        ),
                        const SizedBox(height: 20),
                        NoticeCard(
                          title: strings.text('codeExpired'),
                          message: strings.text('requestNewCode'),
                          color: theme.colorScheme.primary,
                          surface: theme.colorScheme.surfaceContainerHighest,
                        ),
                        if (controller.errorMessage case final messageKey?) ...[
                          const SizedBox(height: 14),
                          Text(
                            strings.text(messageKey),
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ],
                        const Spacer(),
                        const Divider(),
                        const SizedBox(height: 12),
                        PrimaryButton(
                          label: strings.text('verifyAndSignIn'),
                          onPressed: () => _verify(controller),
                          isLoading: controller.isLoading,
                          enabled: _codeController.text.length == 6,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SecondaryTextButton(
                              label: strings.text('resendCode'),
                              onPressed: () => _codeController.clear(),
                            ),
                            Text('·', style: theme.textTheme.bodySmall),
                            SecondaryTextButton(
                              label: strings.text('backToSignIn'),
                              onPressed: widget.onBack,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
