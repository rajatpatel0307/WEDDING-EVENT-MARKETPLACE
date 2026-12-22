import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/workspace_widgets.dart';
import '../../domain/entities/booking_entities.dart';

class BookingSummaryCard extends StatelessWidget {
  const BookingSummaryCard({
    super.key,
    required this.booking,
    required this.onOpen,
  });
  final BookingSummary booking;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(12) > 17;
    final total = Text(
      workspaceMoney(booking.amount),
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
    );
    const totalLabel = Text(
      'Booking total',
      style: TextStyle(fontSize: 11, color: AppColors.muted),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: AppColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Booking #${booking.number}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Icon(
                      AppIcons.arrow,
                      size: 16,
                      color: AppColors.primary,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    BookingStatusPill(status: booking.status),
                    if (booking.paymentStatus.isNotEmpty)
                      BookingStatusPill(status: booking.paymentStatus),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _BookingDate(value: booking.date),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            booking.services.isNotEmpty
                                ? booking.services
                                : booking.event.isNotEmpty
                                ? booking.event
                                : 'Celebration booking',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              height: 1.4,
                              color: AppColors.heading,
                            ),
                          ),
                          if (booking.vendor.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              'By ${booking.vendor}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                          if (booking.services.isNotEmpty &&
                              booking.event.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              booking.event,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (largeText ||
                          workspaceMoney(booking.amount).length > 11)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            totalLabel,
                            const SizedBox(height: 5),
                            total,
                          ],
                        )
                      else
                        Row(
                          children: [
                            const Expanded(child: totalLabel),
                            const SizedBox(width: 10),
                            Flexible(child: total),
                          ],
                        ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Divider(height: 1, color: AppColors.rule),
                      ),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          Text.rich(
                            TextSpan(
                              children: [
                                const TextSpan(
                                  text: 'Paid  ',
                                  style: TextStyle(color: AppColors.muted),
                                ),
                                TextSpan(
                                  text: workspaceMoney(booking.paid),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.workspacePrimary,
                                  ),
                                ),
                              ],
                            ),
                            style: const TextStyle(fontSize: 11),
                          ),
                          Text.rich(
                            TextSpan(
                              children: [
                                const TextSpan(
                                  text: 'Balance  ',
                                  style: TextStyle(color: AppColors.muted),
                                ),
                                TextSpan(
                                  text: workspaceMoney(booking.remaining),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: (booking.remaining?.minor ?? 0) > 0
                                        ? AppColors.primary
                                        : AppColors.ink,
                                  ),
                                ),
                              ],
                            ),
                            style: const TextStyle(fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed: onOpen,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'View details',
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class BookingStatusPill extends StatelessWidget {
  const BookingStatusPill({super.key, required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final positive = const [
      'Completed',
      'Confirmed',
      'Accepted',
      'Paid',
    ].contains(status);
    final negative = const ['Cancelled', 'Rejected', 'Failed'].contains(status);
    final waiting = const [
      'Pending',
      'PaymentPending',
      'PartiallyPaid',
    ].contains(status);
    final color = positive
        ? AppColors.workspacePrimary
        : negative
        ? AppColors.error
        : waiting
        ? AppColors.amberInk
        : AppColors.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            positive
                ? AppIcons.check
                : negative
                ? AppIcons.close
                : Icons.schedule,
            size: 12,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            switch (status) {
              'InProgress' => 'In progress',
              'PaymentPending' => 'Payment pending',
              'PartiallyPaid' => 'Partially paid',
              _ => status,
            },
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingDate extends StatelessWidget {
  const _BookingDate({required this.value});
  final String? value;

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(value ?? '');
    return Semantics(
      label: date == null
          ? 'Booking date not available'
          : 'Booking date ${workspaceDate(value)}',
      excludeSemantics: true,
      child: Container(
        width: MediaQuery.textScalerOf(context).scale(12) > 17 ? 80 : 60,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.blush,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: date == null
              ? const [
                  Icon(AppIcons.calendar, size: 24, color: AppColors.primary),
                  SizedBox(height: 6),
                  Text(
                    'Date pending',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 10, color: AppColors.primary),
                  ),
                ]
              : [
                  Text(
                    DateFormat('dd').format(date),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  Text(
                    DateFormat('MMM').format(date).toUpperCase(),
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    DateFormat('yyyy').format(date),
                    style: const TextStyle(fontSize: 9, color: AppColors.muted),
                  ),
                ],
        ),
      ),
    );
  }
}
