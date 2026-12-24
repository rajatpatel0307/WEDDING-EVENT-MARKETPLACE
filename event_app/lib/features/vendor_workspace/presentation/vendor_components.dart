import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_icons.dart';

/// Keeps vendor content comfortable on phones and bounded on wider screens.
EdgeInsets vendorPagePadding(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  final horizontal = width > 1120 ? (width - 1080) / 2 : 20.0;
  return EdgeInsets.fromLTRB(horizontal, 24, horizontal, 32);
}

class VendorSurface extends StatelessWidget {
  const VendorSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.onSurface.withValues(alpha: .025),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: theme.cardTheme.shape is RoundedRectangleBorder
              ? (theme.cardTheme.shape! as RoundedRectangleBorder).side
              : BorderSide(color: theme.colorScheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
      ),
    );
  }
}

class VendorIconTile extends StatelessWidget {
  const VendorIconTile(this.icon, {super.key, this.size = 36});
  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primaryContainer,
      borderRadius: BorderRadius.circular(11),
    ),
    child: Icon(
      icon,
      size: size / 2,
      color: Theme.of(context).colorScheme.primary,
    ),
  );
}

class VendorResponsiveGrid extends StatelessWidget {
  const VendorResponsiveGrid({
    super.key,
    required this.children,
    this.columns = 2,
    this.minWidth = 150,
    this.spacing = 12,
  });
  final List<Widget> children;
  final int columns;
  final double minWidth, spacing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
      final count =
          ((constraints.maxWidth + spacing) / (minWidth * scale + spacing))
              .floor()
              .clamp(1, columns);
      final width = (constraints.maxWidth - (count - 1) * spacing) / count;
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

class VendorStatCard extends StatelessWidget {
  const VendorStatCard({
    super.key,
    required this.label,
    required this.value,
    this.icon = AppIcons.timeline,
    this.featured = false,
  });
  final String label, value;
  final IconData icon;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = featured
        ? Colors.white
        : theme.textTheme.bodyMedium?.color;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: featured
                      ? 0
                      : MediaQuery.textScalerOf(context).scale(12) * 3,
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: featured
                        ? Colors.white.withValues(alpha: .85)
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Icon(
              icon,
              size: 19,
              color: featured ? Colors.white : theme.colorScheme.primary,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          value,
          style: TextStyle(
            fontSize: featured ? 30 : 25,
            height: 1.25,
            letterSpacing: -.7,
            fontWeight: FontWeight.w600,
            color: foreground,
          ),
        ),
      ],
    );
    return featured
        ? Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(18),
            ),
            child: content,
          )
        : VendorSurface(child: content);
  }
}

class VendorEmptyState extends StatelessWidget {
  const VendorEmptyState({
    super.key,
    this.title = 'Nothing here yet',
    required this.message,
    this.icon = AppIcons.layers,
  });
  final String title, message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: VendorSurface(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
        child: Column(
          children: [
            VendorIconTile(icon, size: 44),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                height: 1.7,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class VendorNavigationRow extends StatelessWidget {
  const VendorNavigationRow({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
    this.subtitle,
  });
  final String title;
  final String? subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(vertical: 5),
    leading: VendorIconTile(icon),
    title: Text(
      title,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
    ),
    subtitle: subtitle == null
        ? null
        : Text(
            subtitle!,
            style: TextStyle(
              fontSize: 11,
              height: 1.6,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
    trailing: Icon(
      AppIcons.chevronRight,
      size: 16,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
    onTap: onTap,
  );
}

class VendorDateRangeFilter extends StatelessWidget {
  const VendorDateRangeFilter({
    super.key,
    required this.from,
    required this.to,
    required this.onChanged,
  });
  final String from, to;
  final void Function(String from, String to) onChanged;

  @override
  Widget build(BuildContext context) {
    final start = DateTime.tryParse(from), end = DateTime.tryParse(to);
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft),
            icon: const Icon(AppIcons.calendar, size: 17),
            label: Text(
              start == null || end == null
                  ? 'Filter by date range'
                  : '${DateFormat('d MMM yy').format(start)} – ${DateFormat('d MMM yy').format(end)}',
            ),
            onPressed: () async {
              final now = DateTime.now();
              final range = await showDateRangePicker(
                context: context,
                firstDate: DateTime(2000),
                lastDate: DateTime(now.year + 10, 12, 31),
                initialDateRange:
                    start != null && end != null && !end.isBefore(start)
                    ? DateTimeRange(start: start, end: end)
                    : null,
                saveText: 'Apply dates',
                helpText: 'Filter by date range',
              );
              if (range != null) {
                onChanged(
                  DateFormat('yyyy-MM-dd').format(range.start),
                  DateFormat('yyyy-MM-dd').format(range.end),
                );
              }
            },
          ),
        ),
        if (from.isNotEmpty || to.isNotEmpty)
          IconButton(
            tooltip: 'Clear date filter',
            onPressed: () => onChanged('', ''),
            icon: const Icon(AppIcons.close, size: 18),
          ),
      ],
    );
  }
}

String vendorReadableLabel(String value) => value
    .replaceAllMapped(RegExp(r'([a-z0-9])([A-Z])'), (m) => '${m[1]} ${m[2]}')
    .replaceAll('_', ' ')
    .replaceFirstMapped(RegExp(r'^.'), (m) => m[0]!.toUpperCase());
