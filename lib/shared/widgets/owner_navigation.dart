import 'package:material_ui/material_ui.dart';

import 'owner_layout.dart';

class OwnerNavigation extends OwnerLayout {
  OwnerNavigation(super.context);
  Widget buildBar(
    bool hasAccess,
    ValueChanged<int> select,
    int selected,
  ) => Material(
    color: surface,
    child: SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: surface,
          border: Border(top: BorderSide(color: border)),
        ),
        padding: const EdgeInsets.fromLTRB(3, 10, 3, 14),
        child: lane([
          for (final (i, ic) in [
            selected == 0 ? Icons.home_rounded : Icons.home_outlined,
            selected == 1
                ? Icons.location_on_rounded
                : Icons.location_on_outlined,
            Icons.confirmation_number_outlined,
            Icons.bar_chart_rounded,
            Icons.more_horiz_rounded,
          ].indexed)
            Expanded(
              child: Semantics(
                selected: i == selected,
                button: true,
                child: InkWell(
                  onTap: hasAccess || i == 0 || i == 4 ? () => select(i) : null,
                  child: col([
                    Container(
                      width: 54,
                      height: 32,
                      decoration: BoxDecoration(
                        color: i == selected ? mint : null,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: ico(ic, 24, i == selected ? accent : muted),
                    ),
                    gap(4),
                    txt(
                      (sw
                          ? ['Mwanzo', 'Maeneo', 'Vifurushi', 'Mauzo', 'Zaidi']
                          : ['Home', 'Sites', 'Plans', 'Sales', 'More'])[i],
                      12,
                      i == selected ? accent : muted,
                      i == selected ? bold : FontWeight.w500,
                    ),
                  ], align: CrossAxisAlignment.center),
                ),
              ),
            ),
        ]),
      ),
    ),
  );
}
