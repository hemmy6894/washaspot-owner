import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';

class ConnectRouterPage extends StatefulWidget {
  const ConnectRouterPage({super.key, required this.siteName});

  final String siteName;

  @override
  State<ConnectRouterPage> createState() => _ConnectRouterPageState();
}

class _ConnectRouterPageState extends State<ConnectRouterPage> {
  int _setupState = 0;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final title = switch (_setupState) {
      1 => strings.text('installerSetup'),
      2 || 3 => strings.text('checkingRouterSetup'),
      4 => strings.text('routerSetupVerified'),
      _ => strings.text('connectARouter'),
    };
    return Scaffold(
      appBar: OwnerAppBar(title: title),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: _setupState == 0
              ? _RegistrationForm(
                  siteName: widget.siteName,
                  onContinue: () => setState(() => _setupState = 1),
                )
              : _SetupStateContent(
                  siteName: widget.siteName,
                  setupState: _setupState,
                  onContinue: () => setState(() => _setupState++),
                  onReturn: () => setState(() => _setupState = 0),
                  onComplete: () => Navigator.of(context).pop(true),
                ),
        ),
      ),
    );
  }
}

class _RegistrationForm extends StatelessWidget {
  const _RegistrationForm({required this.siteName, required this.onContinue});

  final String siteName;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          strings.text('registerEquipmentDescription'),
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 18),
        const LinearProgressIndicator(value: 0.25),
        const SizedBox(height: 7),
        Text(
          strings.text('routerRegisterStepLabel'),
          style: theme.textTheme.labelSmall,
        ),
        const SizedBox(height: 22),
        Text(strings.text('location'), style: theme.textTheme.labelLarge),
        const SizedBox(height: 4),
        Text(siteName, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 18),
        Text(strings.text('routerLabel'), style: theme.textTheme.labelLarge),
        const SizedBox(height: 7),
        TextField(
          decoration: InputDecoration(hintText: strings.text('routerFour')),
        ),
        const SizedBox(height: 16),
        NoticeCard(
          title: strings.text('privateConnection'),
          message: strings.text('registrationDoesNotConnect'),
          color: theme.colorScheme.primary,
          surface: theme.colorScheme.surfaceContainerHighest,
          icon: Icons.lock_outline_rounded,
        ),
        const Spacer(),
        PrimaryButton(
          label: strings.text('registerAndContinue'),
          onPressed: onContinue,
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            strings.text('noCredentialsShown'),
            style: theme.textTheme.labelSmall,
          ),
        ),
      ],
    );
  }
}

class _SetupStateContent extends StatelessWidget {
  const _SetupStateContent({
    required this.siteName,
    required this.setupState,
    required this.onContinue,
    required this.onReturn,
    required this.onComplete,
  });

  final String siteName;
  final int setupState;
  final VoidCallback onContinue;
  final VoidCallback onReturn;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${strings.text('routerFour')} · $siteName',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 18),
        if (setupState == 1)
          NoticeCard(
            title: strings.text('authorizedInstallerOnly'),
            message: strings.text('authorizedSetupHint'),
            color: context.ownerColors.warning,
            surface: context.ownerColors.warningSurface,
            icon: Icons.shield_outlined,
          )
        else ...[
          if (setupState == 2)
            _CheckRow(
              title: strings.text('privateConnection'),
              state: strings.text('runningTest'),
            ),
          if (setupState >= 3)
            _CheckRow(
              title: strings.text('privateConnection'),
              state: strings.text('alreadyVerified'),
            ),
          if (setupState >= 2)
            _CheckRow(
              title: strings.text('guestSignIn'),
              state: setupState == 4
                  ? strings.text('routerSetupVerified')
                  : strings.text('runningTest'),
            ),
          if (setupState >= 2)
            _CheckRow(
              title: strings.text('accountingCheck'),
              state: setupState == 4
                  ? strings.text('routerSetupVerified')
                  : strings.text('waitingForTest'),
            ),
          if (setupState == 4)
            NoticeCard(
              title: strings.text('routerSetupVerified'),
              message: strings.text('routerSetupReadyHint'),
              color: context.ownerColors.success,
              surface: context.ownerColors.successSurface,
              icon: Icons.check_circle_outline_rounded,
            ),
        ],
        const Spacer(),
        PrimaryButton(
          label: switch (setupState) {
            1 => strings.text('continueAuthorizedSetup'),
            2 || 3 => strings.text('refreshCheckResults'),
            _ => strings.text('routerSetupVerified'),
          },
          onPressed: setupState == 4 ? onComplete : onContinue,
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: setupState == 1 ? onReturn : onComplete,
            child: Text(
              strings.text(
                setupState == 1 ? 'returnToConnectionCheck' : 'backToSites',
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({required this.title, required this.state});

  final String title;
  final String state;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const Icon(Icons.checklist_rounded),
      title: Text(title),
      subtitle: Text(state),
    ),
  );
}
