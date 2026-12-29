import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';

class RouterCertificateOption extends StatelessWidget {
  const RouterCertificateOption({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final bool selected;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      value: selected,
      onChanged: onChanged == null
          ? null
          : (value) => onChanged!(value ?? false),
      title: Text(strings.text('routerIncludeSsl')),
      subtitle: selected ? Text(strings.text('routerIncludeSslHint')) : null,
    );
  }
}
