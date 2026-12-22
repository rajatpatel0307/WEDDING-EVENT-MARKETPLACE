import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:event_app/design_system/theme/app_theme.dart';
import 'package:event_app/design_system/components/ui_components.dart';
import 'package:event_app/features/marketplace/marketplace_ui.dart';

class ServiceAvailability extends ConsumerStatefulWidget {
  const ServiceAvailability({super.key, required this.serviceId});
  final String serviceId;
  @override
  ConsumerState<ServiceAvailability> createState() =>
      _ServiceAvailabilityState();
}

class _ServiceAvailabilityState extends ConsumerState<ServiceAvailability> {
  // Backend availability is defined in India time, independently of device zone.
  DateTime _from = DateTime.now().toUtc().add(
    const Duration(hours: 5, minutes: 30),
  );
  bool _opened = false;
  @override
  Widget build(BuildContext context) {
    final key = (
      id: widget.serviceId,
      from: DateFormat('yyyy-MM-dd').format(_from),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading(title: 'Room for your celebration?'),
        const Text(
          'Indicative availability only. Dates are not reserved and may change.',
        ),
        const SizedBox(height: AppSpace.md),
        SecondaryButton(
          label: _opened
              ? 'From ${DateFormat.yMMMd().format(_from)} · Change date'
              : 'Check availability',
          onPressed: () async {
            final now = DateTime.now().toUtc().add(
              const Duration(hours: 5, minutes: 30),
            );
            final date = await showDatePicker(
              context: context,
              initialDate: _from.isBefore(now) ? now : _from,
              firstDate: DateTime(now.year, now.month, now.day),
              lastDate: DateTime(now.year + 2, now.month, now.day),
            );
            if (date != null && mounted) {
              setState(() {
                _from = date;
                _opened = true;
              });
            }
          },
        ),
        if (_opened)
          ref
              .watch(availabilityProvider(key))
              .when(
                loading: () =>
                    const LoadingIndicator(label: 'Checking availability'),
                error: (e, _) => ErrorState(
                  error: e,
                  onRetry: () => ref.invalidate(availabilityProvider(key)),
                ),
                data: (days) => days.isEmpty
                    ? const EmptyState(
                        title: 'No dates provided',
                        message: 'Availability has not been published for this period.',
                      )
                    : Padding(
                        padding: const EdgeInsets.only(top: AppSpace.md),
                        child: Wrap(
                          spacing: AppSpace.sm,
                          runSpacing: AppSpace.sm,
                          children: days
                              .map(
                                (day) => Tooltip(
                                  message:
                                      day.reason ?? 'Available when checked',
                                  child: StatusBadge(
                                    label:
                                        '${DateFormat.MMMd().format(DateTime.parse(day.date))}: ${day.available ? 'Available' : 'Unavailable'}',
                                    positive: day.available,
                                  ),
                                ),
                              )
                              .toList(growable: false),
                        ),
                      ),
              ),
      ],
    );
  }
}
