import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/app_controller.dart';
import '../../core/data/owner_repositories.dart';
import 'owner_layout.dart';
import 'owner_navigation.dart';

class WorkspaceLayout extends OwnerLayout {
  WorkspaceLayout(super.context);
  String get retry => l('Try again', 'Jaribu tena');
  Widget h(String title, [String? more]) => lane([
    Expanded(child: fit(txt(title, 19, ink, heavy))),
    if (more != null) ...[sp(5), txt(more, 13, accent, bold)],
  ]);
  Widget tap(Widget child, VoidCallback? action, {String? label}) {
    if (action == null) return child;
    final button = Semantics(
      button: true,
      child: InkWell(
        onTap: action,
        borderRadius: BorderRadius.circular(16),
        child: child,
      ),
    );
    return label == null ? button : Tooltip(message: label, child: button);
  }

  Widget heroPage(
    String title,
    String sub,
    List<Widget> body, {
    String? parent,
    IconData? icon,
    VoidCallback? action,
    String? label,
    Future<void> Function()? refresh,
  }) {
    final app = context.watch<AppController>();
    final top = MediaQuery.paddingOf(context).top;
    final height =
        200 +
        top +
        (MediaQuery.textScalerOf(context).scale(31) - 31).clamp(0, 80);
    final content = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        Stack(
          children: [
            panorama(h: height),
            pad(
              col([
                gap(top + 16.5),
                lane([
                  if (parent != null) ...[
                    tap(
                      SizedBox(
                        height: 48,
                        child: ico(Icons.arrow_back_rounded, 25, white),
                      ),
                      () => Navigator.maybePop(context),
                      label: MaterialLocalizations.of(context)
                          .backButtonTooltip,
                    ),
                    sp(12),
                  ] else ...[
                    disc(
                      Icons.wifi_rounded,
                      d: 34,
                      fill: foam,
                      tint: deep,
                      r: 11,
                    ),
                    sp(9),
                  ],
                  Expanded(
                    child: fit(
                      txt(
                        parent ?? 'WashaSpot',
                        parent != null ? 16 : 20,
                        white,
                        bold,
                      ),
                    ),
                  ),
                  tap(
                    SizedBox(
                      height: 48,
                      child: Center(
                        child: icon != null
                            ? disc(
                                icon,
                                d: 35,
                                tint: white,
                                fill: white.withAlpha(36),
                                r: 12,
                              )
                            : disc(
                                Icons.person_outline_rounded,
                                d: 35,
                                tint: deep,
                                fill: foam,
                                r: 18,
                              ),
                      ),
                    ),
                    action,
                    label: label,
                  ),
                ]),
                gap(13.5),
                fit(txt(title, 31, white, heavy)),
                gap(2),
                fit(txt(sub, 15, foam)),
              ]),
              19,
            ),
            pad(col([gap(height - 33), ...body, gap(20)]), 16),
          ],
        ),
      ],
    );
    final screen = refresh == null
        ? content
        : RefreshIndicator(onRefresh: refresh, child: content);
    if (parent == null) return screen;
    return Scaffold(
      body: screen,
      bottomNavigationBar: OwnerNavigation(context)
          .buildBar(app.hasSubscriptionAccess, (i) {
            final nav = Navigator.of(context);
            if (i == 1) {
              nav.maybePop();
              return;
            }
            nav.popUntil((route) => route.isFirst);
            app.requestTab(i);
          }, 1),
    );
  }

  Widget score(IconData icon, String value, String label) => Expanded(
    child: col([
      ico(icon, 21),
      gap(6),
      fit(txt(value, 23, ink, heavy)),
      gap(2),
      fit(txt(label, 13, muted)),
    ], align: CrossAxisAlignment.center),
  );
  Widget item(
    IconData icon,
    String name,
    String detail, {
    String? status,
    int level = 0,
    bool arrow = true,
    bool red = false,
    VoidCallback? onTap,
  }) => tap(
    pad(
      lane([
        disc(
          icon,
          d: 40,
          tint: red
              ? v.danger
              : level == 1
              ? v.warning
              : null,
          fill: red
              ? v.dangerSurface
              : level == 1
              ? v.warningSurface
              : null,
        ),
        sp(12),
        Expanded(
          child: col([
            fit(txt(name, 16, red ? v.danger : ink, bold)),
            gap(4),
            fit(txt(detail, 13, muted, reg)),
          ]),
        ),
        if (status != null) ...[
          sp(5),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * .31,
            ),
            child: fit(badge(status, type: level)),
          ),
        ],
        if (arrow) ...[sp(5), ico(Icons.chevron_right_rounded, 19, muted)],
      ]),
      0,
      15,
    ),
    onTap,
  );
  Widget group(List<Widget> items) => box(
    col([
      for (final (i, w) in items.indexed) ...[if (i > 0) line(), w],
    ]),
    x: 15,
    y: 0,
  );
  Widget field(
    String label,
    TextEditingController controller, {
    IconData? icon,
    bool enabled = true,
    String? hint,
    bool obscure = false,
    int? limit,
    TextInputType? keyboardType,
  }) => col([
    txt(label, 14, ink, bold),
    gap(7),
    TextField(
      controller: controller,
      enabled: enabled,
      maxLength: limit,
      keyboardType: keyboardType,
      autocorrect: false,
      enableSuggestions: false,
      obscureText: obscure,
      style: TextStyle(fontSize: 16, color: ink, letterSpacing: 0),
      decoration: decoration(icon, hint),
    ),
    gap(17),
  ]);
  InputDecoration decoration([IconData? icon, String? hint]) => InputDecoration(
    counterText: '',
    filled: true,
    fillColor: surface,
    hintText: hint,
    prefixIcon: icon == null ? null : ico(icon, 19, muted),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: border.withAlpha(173)),
    ),
  );
  Widget? get dropdownIcon => null;
  Widget dropdown(
    String label,
    String? value,
    Map<String, String> values,
    ValueChanged<String?>? onChanged, {
    IconData? icon,
  }) => col([
    txt(label, 14, ink, bold),
    gap(7),
    DropdownButtonFormField<String>(
      icon: dropdownIcon,
      isExpanded: true,
      decoration: decoration(icon),
      initialValue: value,
      items: [
        for (final pair in values.entries)
          DropdownMenuItem(
            value: pair.key,
            child: fit(txt(pair.value, 16, ink, reg)),
          ),
      ],
      onChanged: onChanged,
    ),
    gap(17),
  ]);
  Widget note(IconData icon, String text, {bool warn = false}) => lane([
    ico(icon, 19, warn ? v.warning : muted),
    sp(9),
    Expanded(child: txt(text, 14, warn ? v.warning : muted, reg)),
  ], align: CrossAxisAlignment.start);
  Widget banner(IconData icon, String name, String desc, {bool warn = false}) =>
      box(
        lane([
          disc(icon, d: 39, fill: surface, tint: warn ? v.warning : accent),
          sp(12),
          Expanded(
            child: col([
              txt(name, 16, warn ? v.warning : accent, bold),
              gap(4),
              txt(desc, 14, ink, reg),
            ]),
          ),
        ], align: CrossAxisAlignment.start),
        fill: warn ? v.warningSurface : mint,
        shadow: false,
        x: 14,
        y: 16,
        r: 17,
      );
  Widget contextRow(String name) => pad(
    lane([
      ico(Icons.place_outlined, 18),
      sp(5),
      Expanded(child: fit(txt(name, 15, muted, bold))),
    ]),
    2,
  );
  Widget error(Object? error, {VoidCallback? retryAction}) => box(
    col([
      txt(
        strings.text(
          error is OwnerRepositoryException
              ? error.messageKey
              : 'apiRequestFailed',
        ),
        15,
        v.danger,
      ),
      if (retryAction != null)
        TextButton(
          style: TextButton.styleFrom(foregroundColor: accent),
          onPressed: retryAction,
          child: Text(retry),
        ),
    ]),
  );
}
