import 'package:material_ui/material_ui.dart';

class NoticeCard extends StatelessWidget {
  const NoticeCard({
    super.key,
    required this.title,
    required this.message,
    required this.color,
    required this.surface,
    this.icon = Icons.info_outline_rounded,
    this.showAccentBar = false,
    this.borderColor,
    this.padding = const EdgeInsets.all(14),
  });

  final String title;
  final String message;
  final Color color;
  final Color surface;
  final IconData? icon;
  final bool showAccentBar;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(15),
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showAccentBar) ...[
            Container(
              width: 3,
              height: 38,
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ] else if (icon case final noticeIcon?) ...[
            Icon(noticeIcon, color: color, size: 19),
            const SizedBox(width: 11),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(message, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
