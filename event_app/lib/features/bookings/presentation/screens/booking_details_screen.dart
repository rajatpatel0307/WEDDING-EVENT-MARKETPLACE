import '../../../../core/theme/app_theme.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/workspace_widgets.dart';
import '../../../customer_workspace/customer_workspace_ui.dart';
import '../../../chat/chat_ui.dart';

class BookingDetailsScreen extends ConsumerWidget {
  const BookingDetailsScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) => WorkspaceScaffold(
    title: 'Booking Details',
    commerce: true,
    child: RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(customerBookingProvider(id));
        await settleWorkspaceRefresh(
          ref.read(customerBookingProvider(id).future),
        );
      },
      child: ListView(
        padding: const EdgeInsets.all(21),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          WorkspaceAsync(
            value: ref.watch(customerBookingProvider(id)),
            retry: () => ref.invalidate(customerBookingProvider(id)),
            builder: (data) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WorkspaceHeading(
                  data.summary.number,
                  description:
                      '${data.summary.vendor} · ${workspaceDate(data.summary.date)}',
                ),
                WorkspacePanel(
                  title: 'Booking overview',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        children: [
                          WorkspaceStatus(data.summary.status),
                          WorkspaceStatus(data.summary.paymentStatus),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (data.summary.event.isNotEmpty)
                        Text(data.summary.event),
                      if (data.start != null)
                        Text('${data.start} – ${data.end ?? ''}'),
                      if (data.address != null) Text(data.address!.label),
                      if (data.notes.isNotEmpty) Text(data.notes),
                      if (data.summary.eventId != null)
                        TextButton(
                          onPressed: () =>
                              context.push('/events/${data.summary.eventId}'),
                          child: const Text('Event workspace'),
                        ),
                    ],
                  ),
                ),
                WorkspacePanel(
                  title: 'Services and packages',
                  child: Column(
                    children: [
                      for (final line in data.lines)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(line.name),
                          subtitle: Text(
                            'Quantity ${line.quantity} · ${workspaceMoney(line.total)}',
                          ),
                          trailing: line.serviceId == null
                              ? null
                              : const Icon(AppIcons.arrow, size: 16),
                          onTap: line.serviceId == null
                              ? null
                              : () =>
                                    context.push('/services/${line.serviceId}'),
                        ),
                    ],
                  ),
                ),
                WorkspacePanel(
                  title: 'Payment summary',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (data.subtotal != null)
                        MoneyRow('Subtotal', data.subtotal),
                      if (data.discount != null)
                        MoneyRow('Discount', data.discount),
                      if (data.tax != null) MoneyRow('Tax', data.tax),
                      if (data.platformFee != null)
                        MoneyRow('Platform fee', data.platformFee),
                      MoneyRow(
                        'Booking total',
                        data.summary.amount,
                        emphasize: true,
                      ),
                      MoneyRow('Advance required', data.advance),
                      MoneyRow('Paid', data.summary.paid),
                      MoneyRow('Remaining', data.summary.remaining),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: () => context.push('/pay/booking/$id'),
                        child: const Text('Payment options / server status'),
                      ),
                      StartConversationButton(contextData: {'bookingId': id}),
                    ],
                  ),
                ),
                WorkspacePanel(
                  title: 'Manage this booking',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final policy in data.policies) ...[
                        Text(policy.service),
                        Text('Cancellation: ${policy.cancellation}'),
                        Text('Refund: ${policy.refund}'),
                        if (policy.terms.isNotEmpty) Text(policy.terms),
                        const SizedBox(height: 14),
                      ],
                      Text(data.actionReason),
                      MoneyRow('Refund estimate', data.refundEstimate),
                      Text(data.refundNote),
                      Wrap(
                        spacing: 7,
                        children: [
                          OutlinedButton(
                            onPressed: !data.canCancel
                                ? null
                                : () => context.push('/bookings/$id/cancel'),
                            child: const Text('Request cancellation'),
                          ),
                          OutlinedButton(
                            onPressed: !data.canReschedule
                                ? null
                                : () =>
                                      context.push('/bookings/$id/reschedule'),
                            child: const Text('Request reschedule'),
                          ),
                        ],
                      ),
                      for (final change in data.changes)
                        Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${change.kind} request'),
                              WorkspaceStatus(change.status),
                              Text(change.reason),
                              if (change.date != null)
                                Text(
                                  '${workspaceDate(change.date)} ${change.start ?? ''} – ${change.end ?? ''}',
                                ),
                              if (change.decisionReason != null)
                                Text(change.decisionReason!),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                WorkspacePanel(
                  title: 'Booking activity',
                  child: Column(
                    children: [
                      for (final entry in data.history)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(AppIcons.timeline, size: 20),
                          title: Text(entry.status),
                          subtitle: Text(
                            '${workspaceDate(entry.date)} · ${entry.role}\n${entry.note}',
                          ),
                        ),
                      if (data.history.isEmpty)
                        const Text('No status history was returned.'),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(customerBookingProvider(id)),
                  child: const Text('Refresh booking'),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
