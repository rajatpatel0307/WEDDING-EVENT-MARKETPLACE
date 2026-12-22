import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/workspace_widgets.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../customer_workspace/customer_workspace_ui.dart';

class AddressSelector extends ConsumerStatefulWidget {
  const AddressSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.label = 'Delivery address',
    this.optional = false,
    this.enabled = true,
    this.showSelectedDetails = false,
  });
  final String value, label;
  final ValueChanged<String> onChanged;
  final bool optional, enabled, showSelectedDetails;
  @override
  ConsumerState<AddressSelector> createState() => _AddressSelectorState();
}

class _AddressSelectorState extends ConsumerState<AddressSelector> {
  int _page = 1;
  bool _changing = false;
  @override
  Widget build(BuildContext context) => WorkspaceAsync(
    value: ref.watch(customerAddressesProvider(_page)),
    retry: () => ref.invalidate(customerAddressesProvider(_page)),
    builder: (data) {
      final selected = data.rows.where((a) => a.id == widget.value).firstOrNull;
      if (widget.showSelectedDetails && selected != null && !_changing) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    selected.fullName.isEmpty
                        ? selected.type
                        : selected.fullName,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: widget.enabled
                      ? () => setState(() => _changing = true)
                      : null,
                  child: const Text('Change'),
                ),
              ],
            ),
            Text(
              [selected.type, if (selected.isDefault) 'Default'].join(' · '),
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              selected.label,
              style: const TextStyle(fontSize: 12, height: 1.6),
            ),
            if (selected.phone.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                selected.phone,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        );
      }
      return Column(
        children: [
          WorkspaceSelect(
            label: widget.label,
            value: widget.value,
            items: [
              ('', widget.optional ? 'No saved address' : 'Select an address'),
              if (widget.value.isNotEmpty &&
                  !data.rows.any((a) => a.id == widget.value))
                (widget.value, 'Previously selected address'),
              for (final a in data.rows)
                (
                  a.id,
                  '${a.fullName.isEmpty ? a.type : a.fullName}: ${a.line1}, ${a.city}${a.isDefault ? ' · Default' : ''}',
                ),
            ],
            onChanged: widget.enabled
                ? (value) {
                    setState(() => _changing = false);
                    widget.onChanged(value);
                  }
                : null,
          ),
          if (data.hasMore || _page > 1)
            WorkspacePagination(
              page: _page,
              hasMore: data.hasMore,
              onPage: (p) => setState(() => _page = p),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: widget.enabled
                  ? () async {
                      await context.push('/addresses/create');
                      if (mounted) ref.invalidate(customerAddressesProvider);
                    }
                  : null,
              child: const Text('Add an address'),
            ),
          ),
        ],
      );
    },
  );
}
