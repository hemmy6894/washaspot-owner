import '../../sites/location_layout.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../router_setup_command.dart';
import 'guest_wireless_options.dart';
import 'router_certificate_option.dart';

class GuestSetupSheet extends StatefulWidget {
  const GuestSetupSheet({
    super.key,
    required this.routerId,
    this.showSetupChecks = false,
    this.caption,
    this.ssid,
  });

  final String routerId;
  final String? caption, ssid;
  final bool showSetupChecks;

  @override
  State<GuestSetupSheet> createState() => _GuestSetupSheetState();
}

class _GuestSetupSheetState extends State<GuestSetupSheet> {
  RouterOnboarding? receipt;
  bool busy = false;
  String? error;
  bool available = false;
  bool verified = false;
  bool _awaitingConfirmation = false;
  bool _includeSsl = false;
  final _wireless = GuestWirelessDraft();

  @override
  void initState() {
    super.initState();
    check();
  }

  @override
  void dispose() {
    _wireless.name.dispose();
    super.dispose();
  }

  Future<void> _readStatus() async {
    final status = await context
        .read<RouterSetupRepository>()
        .fetchRouterOnboarding(widget.routerId);
    if (!mounted) return;
    setState(() {
      available =
          status.guestSetupAvailable && status.routerId == widget.routerId;
      if (available) _wireless.load(status, widget.ssid);
      verified = available && status.guestVerified;
      if (!available || verified) receipt = null;
      if (!available) {
        error = 'guestSetupWait';
      } else if (!verified && (_awaitingConfirmation || receipt != null)) {
        error = 'guestCheckPending';
      }
    });
  }

  Future<void> check() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await _readStatus();
    } on OwnerRepositoryException catch (e) {
      if (mounted) setState(() => error = e.messageKey);
    } catch (_) {
      if (mounted) setState(() => error = 'apiRequestFailed');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> prepare() async {
    if (busy ||
        !available ||
        verified ||
        receipt != null ||
        _awaitingConfirmation) {
      return;
    }
    if (!_wireless.valid) {
      setState(() => _wireless.showError = true);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final repo =
          context.read<RouterSetupRepository>() as GuestSetupRepository;
      final result = await repo.prepareGuestSetup(
        widget.routerId,
        pairing: false,
        wifiMode: _wireless.mode,
        wifiSsid: _wireless.ssid,
      );
      if (!mounted) return;
      if (result.routerId.isNotEmpty && result.routerId != widget.routerId) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
      if (result.status == 'VERIFIED') {
        // The prepare endpoint returns only a status. Confirm it for this router.
        _awaitingConfirmation = true;
        await _readStatus();
      } else if (result.status == 'PENDING' &&
          result.command?.trim().isNotEmpty == true &&
          result.testCode?.trim().isNotEmpty == true) {
        setState(() => receipt = result);
      } else {
        setState(() => error = 'guestSetupWait');
      }
    } on OwnerRepositoryException catch (e) {
      if (mounted) setState(() => error = e.messageKey);
    } catch (_) {
      if (mounted) setState(() => error = 'apiRequestFailed');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final u = LocationLayout(context);
    final command = receipt?.command;
    final canStart = available && !_awaitingConfirmation;
    void close() => Navigator.of(context).pop();

    final wifi =
        receipt?.wifiSsid ??
        _wireless.ssid ??
        widget.ssid ??
        u.l('guest Wi-Fi', 'Wi-Fi ya wageni');
    if (verified) {
      return u.sheet(u.l('Guest Wi-Fi verified', 'Wi-Fi imethibitishwa'), [
        u.banner(
          Icons.done_rounded,
          wifi,
          u.l(
            'Sign-in and usage checks passed.',
            'Ukaguzi wa kuingia na matumizi umefaulu.',
          ),
        ),
        u.gap(20),
        if (widget.showSetupChecks)
          u.primary(
            s.text('viewSetupChecks'),
            onPressed: () => Navigator.pop(context, true),
          ),
        if (widget.showSetupChecks)
          u.secondary(u.routerDetail, onPressed: close)
        else
          u.primary(u.routerDetail, onPressed: close),
      ]);
    }
    return u.sheet(u.setup, [
      if (widget.caption != null) ...[u.contextRow(widget.caption!), u.gap(13)],
      if (canStart && command == null) ...[
        u.note(Icons.shield_outlined, s.text('guestInstallScope')),
        u.gap(12),
        GuestWirelessOptions(draft: _wireless, busy: busy),
        RouterCertificateOption(
          selected: _includeSsl,
          onChanged: busy ? null : (v) => setState(() => _includeSsl = v),
        ),
      ],
      if (command != null) ...[
        u.instruction(
          1,
          u.l(
            'Use a computer on this router’s network.',
            'Tumia kompyuta kwenye mtandao wa ruta hii.',
          ),
        ),
        u.instruction(
          2,
          u.l(
            'In WebFig, open Terminal and paste the command once.',
            'Fungua Terminal kwenye WebFig na ubandike amri mara moja.',
          ),
        ),
        u.instruction(
          3,
          u.l(
            'Join $wifi and try the free setup pass within 15 minutes.',
            'Jiunge na $wifi na ujaribu vocha ndani ya dakika 15.',
          ),
        ),
        u.gap(13),
        u.box(
          u.lane([
            Expanded(
              child: u.txt(u.l('Test pass', 'Vocha ya majaribio'), 14, u.muted),
            ),
            Flexible(
              child: SelectableText(
                receipt!.testCode!,
                style: TextStyle(color: u.accent, fontWeight: bold),
              ),
            ),
          ]),
          fill: u.mint,
          y: 13,
          r: 13,
          shadow: false,
        ),
        u.gap(18),
      ],
      if (error != null) ...[u.txt(s.text(error!), 15, u.v.warning), u.gap(15)],
      if (command != null) ...[
        u.primary(
          s.text('copyRouterCommand'),
          ic: Icons.copy_rounded,
          onPressed: busy || !available
              ? null
              : () => copyRouterCommand(
                  context,
                  routerSetupCommand(command, includeSsl: _includeSsl),
                ),
        ),
        u.secondary(s.text('checkGuestStatus'), onPressed: busy ? null : check),
      ] else
        u.primary(
          s.text(canStart ? 'startRouterSetup' : 'checkGuestStatus'),
          loading: busy,
          onPressed: canStart ? prepare : check,
        ),
    ], busy: busy);
  }
}
