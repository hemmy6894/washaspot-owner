import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../../sites/location_layout.dart';

/// Keep local edits through pairing status refreshes.
class GuestWirelessDraft {
  final name = TextEditingController();
  String mode = 'EXTERNAL';
  List<String> modes = const [];
  bool _initialized = false;
  bool showError = false;

  void load(RouterOnboarding status, [String? siteName]) {
    modes = status.wifiModes;
    if (_initialized) return;
    _initialized = true;
    if (modes.contains(status.wifiMode)) mode = status.wifiMode;
    name.text = status.wifiSsid ?? siteName ?? '';
  }

  String? get ssid => mode == 'EXTERNAL' ? null : name.text.trim();

  bool get valid {
    final value = ssid;
    if (value == null) return true;
    return modes.contains(mode) &&
        value.isNotEmpty &&
        utf8.encode(value).length <= 32 &&
        !RegExp(r'[\p{Cc}\p{Cf}]', unicode: true).hasMatch(value);
  }
}

class GuestWirelessOptions extends StatefulWidget {
  const GuestWirelessOptions({
    super.key,
    required this.draft,
    required this.busy,
  });
  final GuestWirelessDraft draft;
  final bool busy;

  @override
  State<GuestWirelessOptions> createState() => _GuestWirelessOptionsState();
}

class _GuestWirelessOptionsState extends State<GuestWirelessOptions> {
  @override
  Widget build(BuildContext context) {
    final u = LocationLayout(context);
    final draft = widget.draft;
    final choices = {
      'EXTERNAL': u.l('External AP', 'AP ya nje'),
      'BUILT_IN': u.l('Built-in Wi-Fi', 'Wi-Fi ya ruta'),
      'BOTH': u.l('Both', 'Zote mbili'),
    };
    final bytes = utf8.encode(draft.ssid ?? '').length;
    return u.col([
      if (draft.modes.any((m) => m == 'BUILT_IN' || m == 'BOTH')) ...[
        u.txt(u.l('Wi-Fi source', 'Chanzo cha Wi-Fi'), 15, u.ink, bold),
        u.gap(6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final entry in choices.entries)
              if (draft.modes.contains(entry.key))
                ChoiceChip(
                  label: Text(entry.value),
                  selected: draft.mode == entry.key,
                  selectedColor: u.mint,
                  checkmarkColor: u.accent,
                  labelStyle: TextStyle(
                    color: draft.mode == entry.key ? u.accent : u.ink,
                  ),
                  onSelected: widget.busy
                      ? null
                      : (_) => setState(() {
                          draft.mode = entry.key;
                          draft.showError = false;
                        }),
                ),
          ],
        ),
        u.gap(10),
      ],
      if (draft.mode != 'EXTERNAL') ...[
        TextField(
          controller: draft.name,
          enabled: !widget.busy,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: u.l('Guest Wi-Fi name', 'Jina la Wi-Fi ya wageni'),
            counterText: '$bytes/32',
            errorMaxLines: 3,
            errorText: draft.showError && !draft.valid
                ? AppStrings.of(context).text('guestWifiNameInvalid')
                : null,
          ),
        ),
        u.txt(
          u.l(
            'Requires an active local Wi-Fi radio. Guests join without a password and sign in through WashaSpot.',
            'Washa Wi-Fi ya ruta kwanza. Wageni hujiunga bila nenosiri na kuingia kupitia WashaSpot.',
          ),
          14,
          u.muted,
        ),
        u.gap(10),
      ],
      if (draft.mode != 'BUILT_IN') ...[
        u.txt(
          draft.mode == 'BOTH'
              ? u.l(
                  'Use the same open Wi-Fi name on your external AP with VLAN 20.',
                  'Tumia jina hilo bila nenosiri kwenye AP ya nje na VLAN 20.',
                )
              : u.l(
                  'Set your external AP to tag guest Wi-Fi with VLAN 20.',
                  'Weka VLAN 20 kwa Wi-Fi ya wageni kwenye AP ya nje.',
                ),
          14,
          u.muted,
        ),
        u.gap(12),
      ],
    ]);
  }
}
