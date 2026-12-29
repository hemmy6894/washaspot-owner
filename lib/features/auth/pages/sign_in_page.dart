import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/notice_card.dart';
import '../auth_controller.dart';
import '../auth_scaffold.dart';

import 'create_business_page.dart';
import 'request_password_reset_page.dart';

void _completeSignIn(BuildContext context, OwnerProfile profile) {
  context.read<AppController>().signIn(profile);
  Navigator.of(context).popUntil((route) => route.isFirst);
}

class SignInPage extends StatefulWidget {
  const SignInPage({
    super.key,
    this.challenge,
    this.registrationSucceeded = false,
    this.initialEmail,
  });

  final SignInChallenge? challenge;
  final bool registrationSucceeded;
  final String? initialEmail;

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _selectedOwnerId;
  SignInChallenge? _challenge;

  @override
  void initState() {
    super.initState();
    _challenge = widget.challenge;
    _emailController.text = widget.initialEmail ?? '';
  }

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
    final result = await context.read<SignInController>().submit(
      _emailController.text.trim(),
      _passwordController.text,
      ownerId: _selectedOwnerId,
    );
    if (!mounted || result == null) return;
    switch (result) {
      case SignedIn(:final profile):
        _completeSignIn(context, profile);
      case SignInChallenge():
        setState(() => _challenge = result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final signInController = context.watch<SignInController>();
    final errorMessageKey =
        signInController.errorMessage ??
        context.watch<AppController>().sessionRestoreErrorMessageKey;

    if (_challenge case final challenge?) {
      return _EmailCodeState(
        challenge: challenge,
        onBack: () => setState(() => _challenge = null),
        onChallengeUpdated: (value) => setState(() => _challenge = value),
      );
    }

    return AuthScaffold(
      title: strings.text('signIn'),
      caption: strings.text('signInDescription'),
      content: [
        if (widget.registrationSucceeded) ...[
          NoticeCard(
            title: strings.text('registrationSuccessTitle'),
            message: strings.text('registrationSuccessBody'),
            icon: Icons.check_circle_outline_rounded,
            color: context.ownerColors.success,
            surface: context.ownerColors.successSurface,
          ),
          const SizedBox(height: 16),
        ],

        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              authFieldLabel(context, strings.text('email')),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [
                  AutofillHints.username,
                  AutofillHints.email,
                ],
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.mail_outline_rounded, size: 21),
                  hintText: strings.text('enterEmail'),
                ),
                validator: (value) =>
                    value != null &&
                        value.contains('@') &&
                        !value.startsWith('@')
                    ? null
                    : strings.text('invalidEmail'),
              ),

              const SizedBox(height: 9),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    strings.text('password'),
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0,
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(40, 41),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => const RequestPasswordResetPage(),
                      ),
                    ),
                    child: Text(
                      strings.text('forgotPassword'),
                      style: const TextStyle(fontSize: 13.4),
                    ),
                  ),
                ],
              ),
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 21),
                  hintText: strings.text('enterPassword'),
                ),
                validator: (value) => value == null || value.isEmpty
                    ? strings.text('passwordRequired')
                    : null,
              ),
              if (signInController.ownerIds.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  strings.text('ownerId'),
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _selectedOwnerId,
                  isExpanded: true,
                  hint: Text(strings.text('ownerIdHint')),
                  items: signInController.ownerIds
                      .map(
                        (id) => DropdownMenuItem(
                          value: id,
                          child: Text(
                            signInController.ownerNames[id] ?? id,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: signInController.isLoading
                      ? null
                      : (id) => setState(() => _selectedOwnerId = id),
                  validator: (id) => id == null
                      ? strings.text('ownerSelectionRequired')
                      : null,
                ),
              ],
              if (errorMessageKey case final messageKey?) ...[
                const SizedBox(height: 14),
                Text(
                  strings.text(messageKey),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],

              const SizedBox(height: 24),
              AuthAction(
                label: strings.text('signIn'),
                onPressed: _submit,
                isLoading: signInController.isLoading,
              ),
              const SizedBox(height: 25),
              Row(
                children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      strings.text('newToWashaSpot'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        letterSpacing: 0,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 52),
                  foregroundColor: theme.colorScheme.secondary,
                  side: BorderSide(
                    color: theme.colorScheme.secondary.withAlpha(114),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  textStyle: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    letterSpacing: 0,
                  ),
                ),
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const CreateBusinessPage(),
                  ),
                ),
                icon: const Icon(Icons.storefront_outlined, size: 20),
                label: Text(
                  strings.text('createBusiness'),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EmailCodeState extends StatefulWidget {
  const _EmailCodeState({
    required this.challenge,
    required this.onBack,
    required this.onChallengeUpdated,
  });

  final SignInChallenge challenge;
  final VoidCallback onBack;
  final ValueChanged<SignInChallenge> onChallengeUpdated;

  @override
  State<_EmailCodeState> createState() => _EmailCodeStateState();
}

class _EmailCodeStateState extends State<_EmailCodeState> {
  final _codeController = TextEditingController();
  Timer? _challengeTimer;
  DateTime? _resendAvailableAt;

  @override
  void initState() {
    super.initState();
    _setChallengeClock(widget.challenge);
  }

  @override
  void didUpdateWidget(covariant _EmailCodeState oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.challenge.challengeId != widget.challenge.challengeId) {
      _setChallengeClock(widget.challenge);
    }
  }

  void _setChallengeClock(SignInChallenge challenge) {
    _resendAvailableAt = DateTime.now().add(
      Duration(seconds: challenge.resendAfterSeconds),
    );
    _challengeTimer?.cancel();
    if (challenge.resendAfterSeconds > 0 || challenge.expiresAt != null) {
      _challengeTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  int get _resendSecondsRemaining {
    final availableAt = _resendAvailableAt;
    if (availableAt == null) return 0;
    final remaining = availableAt.difference(DateTime.now()).inMilliseconds;
    return remaining <= 0 ? 0 : (remaining / 1000).ceil();
  }

  bool get _codeExpired {
    final expiry = widget.challenge.expiresAt;
    return expiry != null && !DateTime.now().isBefore(expiry);
  }

  bool get _validCode =>
      RegExp(r'^[0-9]{6}$').hasMatch(_codeController.text) && !_codeExpired;

  @override
  void dispose() {
    _challengeTimer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _verify(MfaController controller) async {
    if (!_validCode || controller.isLoading) {
      return;
    }
    final profile = await controller.verify(
      widget.challenge,
      _codeController.text,
    );
    if (profile != null && mounted) {
      _completeSignIn(context, profile);
    }
  }

  Future<void> _resend(MfaController controller) async {
    if (controller.isLoading || _resendSecondsRemaining > 0) return;
    final challenge = await controller.resend(widget.challenge);
    if (challenge != null && mounted) {
      _codeController.clear();
      _setChallengeClock(challenge);
      widget.onChallengeUpdated(challenge);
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
          return AuthScaffold(
            title: strings.text('verifyTitle'),
            caption: strings.text('sentTo', {
              'email': widget.challenge.maskedEmail,
            }),
            content: [
              authFieldLabel(context, strings.text('sixDigitCode')),
              SizedBox(
                height: 56,
                child: Stack(
                  children: [
                    Row(
                      children: List.generate(6, (index) {
                        final digits = _codeController.text;
                        final isCurrent =
                            index == digits.length && !_codeExpired;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: index == 5 ? 0 : 8),
                            child: Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surface,
                                border: Border.all(
                                  width: isCurrent ? 1.6 : 1,
                                  color: isCurrent
                                      ? theme.colorScheme.secondary
                                      : theme.colorScheme.outline,
                                ),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Text(
                                index < digits.length ? digits[index] : '–',
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    Positioned.fill(
                      child: Semantics(
                        label: strings.text('sixDigitCode'),
                        child: TextField(
                          controller: _codeController,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.oneTimeCode],
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          maxLength: 6,
                          showCursor: false,
                          style: const TextStyle(color: Colors.transparent),
                          onChanged: (_) => setState(() {}),
                          onSubmitted: (_) => _verify(controller),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            counterText: '',
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_codeExpired) ...[
                const SizedBox(height: 14),
                Text(
                  strings.text('expiredCode'),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],
              if (controller.errorMessage case final messageKey?) ...[
                const SizedBox(height: 14),
                Text(
                  strings.text(messageKey),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],

              const SizedBox(height: 22),
              AuthAction(
                label: strings.text('verifyAndSignIn'),
                onPressed: () => _verify(controller),
                isLoading: controller.isLoading,
                enabled: _validCode,
              ),
              const SizedBox(height: 11),
              TextButton.icon(
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(
                  _resendSecondsRemaining > 0
                      ? strings.text('resendCodeWait', {
                          'count': '$_resendSecondsRemaining',
                        })
                      : strings.text('resendCode'),
                ),
                onPressed: controller.isLoading || _resendSecondsRemaining > 0
                    ? null
                    : () => _resend(controller),
              ),
              const SizedBox(height: 7),
              const Divider(),
              backToSignIn(context, widget.onBack),
            ],
          );
        },
      ),
    );
  }
}
