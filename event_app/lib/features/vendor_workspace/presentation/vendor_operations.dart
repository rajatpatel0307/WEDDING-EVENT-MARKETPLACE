import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../chat/chat_ui.dart';
import '../../invoices/invoices_ui.dart';
import '../vendor_workspace.dart';
import 'vendor_providers.dart';
import 'vendor_widgets.dart';

class VendorBookingsScreen extends ConsumerStatefulWidget {
  const VendorBookingsScreen({super.key, this.orders = false});
  final bool orders;
  @override
  ConsumerState<VendorBookingsScreen> createState() => _BookingsState();
}

class _BookingsState extends ConsumerState<VendorBookingsScreen> {
  int page = 1;
  String search = '', status = '', from = '', to = '', payment = '';
  @override
  Widget build(BuildContext context) {
    final path = widget.orders ? '/orders' : '/records/bookings';
    final provider = vendorDataProvider(
      vendorRead(
        path,
        query: {
          'page': page,
          'q': search,
          'status': status,
          widget.orders ? 'paymentStatus' : 'payment': payment,
          if (from.isNotEmpty) widget.orders ? 'from' : 'eventFrom': from,
          if (to.isNotEmpty) widget.orders ? 'to' : 'eventTo': to,
        },
      ),
    );
    final stats = vendorDataProvider(vendorRead('/bookings/statistics'));
    return VendorScaffold(
      title: widget.orders ? 'Orders' : 'All Bookings',
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(provider);
          ref.invalidate(stats);
          await settleWorkspaceRefresh(ref.read(provider.future));
        },
        child: ListView(
          padding: vendorPagePadding(context),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            VendorHeading(
              widget.orders ? 'Orders' : 'All Bookings',
              description: widget.orders
                  ? 'Manage your own items and fulfillment within shared customer orders.'
                  : 'Every celebration, clearly connected.',
            ),
            if (!widget.orders)
              VendorAsync(
                value: ref.watch(stats),
                retry: () => ref.invalidate(stats),
                builder: (raw) => VendorResponsiveGrid(
                  columns: 4,
                  children: [
                    for (final entry in vendorObject(raw).entries)
                      VendorStatCard(
                        label: vendorReadableLabel(entry.key),
                        value: vendorText(entry.value),
                        icon: AppIcons.calendar,
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            VendorPanel(
              title: widget.orders ? 'Find an order' : 'Find a booking',
              icon: AppIcons.filter,
              children: [
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Search reference, customer or service',
                  ),
                  onSubmitted: (v) => setState(() {
                    search = v;
                    page = 1;
                  }),
                ),
                VendorResponsiveGrid(
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: status,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Status'),
                      items: [
                        for (final s
                            in widget.orders
                                ? [
                                    '',
                                    'Pending',
                                    'Processing',
                                    'Shipped',
                                    'OutForDelivery',
                                    'Delivered',
                                    'Cancelled',
                                  ]
                                : [
                                    '',
                                    'requests',
                                    'upcoming',
                                    'active',
                                    'completed',
                                    'cancelled',
                                    'cancellations',
                                    'reschedules',
                                  ])
                          DropdownMenuItem(
                            value: s,
                            child: Text(
                              s.isEmpty
                                  ? 'All statuses'
                                  : vendorReadableLabel(s),
                            ),
                          ),
                      ],
                      onChanged: (v) => setState(() {
                        status = v!;
                        page = 1;
                      }),
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: payment,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Payment status',
                      ),
                      items: [
                        for (final s
                            in widget.orders
                                ? ['', 'Pending', 'Paid', 'Failed']
                                : [
                                    '',
                                    'Pending',
                                    'PartiallyPaid',
                                    'Paid',
                                    'Failed',
                                    'RefundPending',
                                    'Refunded',
                                    'PartiallyRefunded',
                                  ])
                          DropdownMenuItem(
                            value: s,
                            child: Text(
                              s.isEmpty
                                  ? 'All payment states'
                                  : vendorReadableLabel(s),
                            ),
                          ),
                      ],
                      onChanged: (v) => setState(() {
                        payment = v!;
                        page = 1;
                      }),
                    ),
                  ],
                ),
                VendorDateRangeFilter(
                  from: from,
                  to: to,
                  onChanged: (start, end) => setState(() {
                    from = start;
                    to = end;
                    page = 1;
                  }),
                ),
              ],
            ),
            VendorAsync(
              value: ref.watch(provider),
              retry: () => ref.invalidate(provider),
              builder: (raw) {
                final d = VendorPage.fromJson(vendorObject(raw));
                return Column(
                  children: [
                    if (d.rows.isEmpty) vendorEmpty(),
                    for (final row in d.rows)
                      VendorPanel(
                        title: vendorText(row['number']),
                        children: [
                          VendorBadge(vendorText(row['status'])),
                          vendorPair('Customer', row['customer']),
                          vendorPair(
                            widget.orders ? 'Products' : 'Services',
                            row[widget.orders ? 'items' : 'services'],
                          ),
                          if (!widget.orders) vendorPair('Event', row['event']),
                          vendorPair(
                            widget.orders ? 'Ordered' : 'Event date',
                            vendorDate(
                              vendorText(
                                row[widget.orders ? 'createdAt' : 'eventDate'],
                              ),
                            ),
                          ),
                          if (!widget.orders)
                            vendorPair('Booking time', row['bookingTime']),
                          vendorPair(
                            'Quantity',
                            row[widget.orders ? 'quantity' : 'bookingQuantity'],
                          ),
                          vendorPair(
                            'Amount',
                            vendorMoney(
                              row[widget.orders ? 'total' : 'amount'],
                            ),
                          ),
                          vendorPair('Payment', row['paymentStatus']),
                          OutlinedButton(
                            onPressed: () => context.push(
                              '/vendor/${widget.orders ? 'orders' : 'bookings'}/${row['id']}',
                            ),
                            child: const Text('View details'),
                          ),
                        ],
                      ),
                    VendorPager(
                      data: d,
                      change: (p) => setState(() => page = p),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class VendorBookingScreen extends ConsumerWidget {
  const VendorBookingScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = '/bookings/$id',
        provider = vendorDataProvider(vendorRead(path)),
        state = ref.watch(vendorMutationProvider(path));
    Future<void> action(
      String suffix,
      Map<String, Object?> input,
      String title, {
      bool required = true,
    }) async {
      final reason = await vendorReason(context, title, required: required);
      if (reason == null) return;
      await ref.read(vendorMutationProvider(path).notifier).run(
        '$path/$suffix',
        'POST',
        {
          ...input,
          if (suffix == 'decision') 'note': reason else 'reason': reason,
        },
      );
    }

    return VendorScaffold(
      title: 'Booking details',
      actions: [
        IconButton(
          tooltip: 'Refresh booking',
          onPressed: () => ref.invalidate(provider),
          icon: const Icon(AppIcons.refresh),
        ),
      ],
      child: ListView(
        padding: vendorPagePadding(context),
        children: [
          VendorMutationNotice(state),
          VendorAsync(
            value: ref.watch(provider),
            retry: () => ref.invalidate(provider),
            builder: (raw) {
              final d = vendorObject(raw),
                  b = vendorObject(d['booking']),
                  management = vendorObject(d['management']),
                  actions = (management['actions'] as List).map(vendorText),
                  enabled = !state.busy && !state.unknown;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  VendorHeading(
                    vendorText(b['BookingNumber']),
                    description: 'Review the event, payment state and customer requirements.',
                  ),
                  VendorBadge(vendorText(b['BookingStatus'])),
                  VendorPanel(
                    title: 'Customer & event',
                    children: [
                      for (final c in vendorObject(d['customer']).entries)
                        vendorPair(c.key, c.value),
                      vendorPair(
                        'Event date',
                        vendorDate(vendorText(b['BookingDate'])),
                      ),
                      vendorPair('Start', b['StartTime']),
                      vendorPair('End', b['EndTime']),
                      vendorPair('Requirements', b['CustomerNotes']),
                      StartConversationButton(contextData: {'bookingId': id}),
                    ],
                  ),
                  VendorPanel(
                    title: 'Services & packages',
                    children: [
                      for (final item in vendorRows(d['items']))
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              vendorText(item['name']),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            vendorPair('Quantity', item['quantity']),
                            vendorPair(
                              'Unit price',
                              vendorMoney(item['price']),
                            ),
                            vendorPair('Total', vendorMoney(item['total'])),
                            if (item['description'] != null)
                              Text(vendorText(item['description'])),
                          ],
                        ),
                    ],
                  ),
                  VendorPanel(
                    title: 'Payment summary',
                    children: [
                      VendorBadge(vendorText(b['PaymentStatus'])),
                      for (final p in const [
                        ('TotalAmount', 'Total booking value'),
                        ('AdvanceAmount', 'Required advance'),
                        ('PaidAmount', 'Amount paid'),
                        ('RemainingAmount', 'Remaining balance'),
                      ])
                        vendorPair(p.$2, vendorMoney(b[p.$1])),
                      vendorPair(
                        'Refund estimate',
                        vendorMoney(d['refundEstimate']),
                      ),
                      Text(vendorText(d['refundNote'])),
                    ],
                  ),
                  if (b['BookingStatus'] == 'Pending')
                    VendorPanel(
                      title: 'Your response',
                      children: [
                        const Text(
                          'Review availability and payment details before saving your decision.',
                        ),
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: [
                            FilledButton(
                              onPressed: enabled
                                  ? () => action(
                                      'decision',
                                      {
                                        'action': 'Accept',
                                        'expectedUpdatedAt': b['UpdatedAt'],
                                      },
                                      'Accept booking?',
                                      required: false,
                                    )
                                  : null,
                              child: const Text('Accept booking'),
                            ),
                            OutlinedButton(
                              onPressed: enabled
                                  ? () => action('decision', {
                                      'action': 'Reject',
                                      'expectedUpdatedAt': b['UpdatedAt'],
                                    }, 'Reject booking — provide a reason')
                                  : null,
                              child: const Text('Reject booking'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  VendorPanel(
                    title: 'Booking actions',
                    children: [
                      Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        children: [
                          for (final next in actions.where(
                            (s) => [
                              'Confirmed',
                              'InProgress',
                              'Completed',
                              'Disputed',
                            ].contains(s),
                          ))
                            OutlinedButton(
                              onPressed: enabled
                                  ? () => action(
                                      'status',
                                      {
                                        'status': next,
                                        'expectedUpdatedAt': b['UpdatedAt'],
                                      },
                                      '${{'Confirmed': 'Confirm booking', 'InProgress': 'Start service', 'Completed': 'Complete service', 'Disputed': 'Report dispute'}[next]}?',
                                    )
                                  : null,
                              child: Text(
                                {
                                  'Confirmed': 'Confirm booking',
                                  'InProgress': 'Start service',
                                  'Completed': 'Complete service',
                                  'Disputed': 'Report dispute',
                                }[next]!,
                              ),
                            ),
                          if (b['CommerceCheckoutKey'] != null &&
                              b['BookingStatus'] == 'Confirmed')
                            OutlinedButton(
                              onPressed: enabled
                                  ? () => action(
                                      'complete',
                                      {'expectedUpdatedAt': b['UpdatedAt']},
                                      'Complete reservation after its duration?',
                                    )
                                  : null,
                              child: const Text('Complete reservation'),
                            ),
                          if ((d['actions'] as Map?)?['cancel'] == true)
                            OutlinedButton(
                              onPressed: enabled
                                  ? () => action('change-requests', {
                                      'kind': 'Cancellation',
                                    }, 'Request cancellation?')
                                  : null,
                              child: const Text('Request cancellation'),
                            ),
                        ],
                      ),
                      const Text(
                        'Available actions depend on the booking, payment balance and reserved time. Refunds and payment updates are managed separately.',
                      ),
                    ],
                  ),
                  VendorPanel(
                    title: 'Cancellation & rescheduling requests',
                    children: [
                      if (vendorRows(d['requests']).isEmpty)
                        vendorEmpty('No change requests.'),
                      for (final request in vendorRows(d['requests']))
                        VendorPanel(
                          title: vendorText(request['kind']),
                          children: [
                            VendorBadge(vendorText(request['status'])),
                            Text(vendorText(request['reason'])),
                            if (request['date'] != null)
                              vendorPair(
                                'Proposed date',
                                vendorDate(vendorText(request['date'])),
                              ),
                            if (request['start'] != null)
                              vendorPair(
                                'Proposed time',
                                '${request['start']} – ${request['end']}',
                              ),
                            if (request['location'] is Map)
                              vendorPair(
                                'Proposed location',
                                (request['location'] as Map).values
                                    .whereType<String>()
                                    .join(', '),
                              ),
                            if (request['decisionReason'] != null)
                              Text(vendorText(request['decisionReason'])),
                            if (request['status'] == 'Pending' &&
                                request['canDecide'] == true)
                              Wrap(
                                spacing: 7,
                                children: [
                                  for (final decision in ['Approve', 'Reject'])
                                    OutlinedButton(
                                      onPressed: enabled
                                          ? () => action(
                                              'change-requests/${request['id']}/decision',
                                              {'action': decision},
                                              '$decision ${vendorText(request['kind']).toLowerCase()} request?',
                                            )
                                          : null,
                                      child: Text(decision),
                                    ),
                                ],
                              ),
                          ],
                        ),
                    ],
                  ),
                  VendorPanel(
                    title: 'Policies agreed at booking',
                    children: [
                      for (final p in vendorRows(d['policy']))
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final key in [
                              'service',
                              'cancellation',
                              'refund',
                              'terms',
                            ])
                              if (p[key] != null) vendorPair(key, p[key]),
                          ],
                        ),
                    ],
                  ),
                  VendorPanel(
                    title: 'History',
                    children: [
                      for (final h in vendorRows(d['history']))
                        vendorPair(
                          '${vendorDate(vendorText(h['createdAt']))} · ${vendorText(h['status'])}',
                          h['note'],
                        ),
                    ],
                  ),
                  VendorPanel(
                    title: 'Refund history',
                    children: [
                      if (vendorRows(d['refunds']).isEmpty)
                        vendorEmpty('No recorded refunds.'),
                      for (final r in vendorRows(d['refunds']))
                        vendorPair(
                          vendorText(r['status']),
                          vendorMoney(r['amount']),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class VendorOrderScreen extends ConsumerWidget {
  const VendorOrderScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = '/orders/$id',
        provider = vendorDataProvider(vendorRead(path)),
        state = ref.watch(vendorMutationProvider(path));
    return VendorScaffold(
      title: 'Order details',
      actions: [
        IconButton(
          tooltip: 'Refresh order',
          onPressed: () => ref.invalidate(provider),
          icon: const Icon(AppIcons.refresh),
        ),
      ],
      child: ListView(
        padding: vendorPagePadding(context),
        children: [
          VendorMutationNotice(state),
          VendorAsync(
            value: ref.watch(provider),
            retry: () => ref.invalidate(provider),
            builder: (raw) {
              final d = vendorObject(raw);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  VendorHeading(
                    vendorText(d['number']),
                    description:
                        'Your authorized products and fulfillment status.',
                  ),
                  VendorBadge(vendorText(d['status'])),
                  vendorPair('Payment status', d['paymentStatus']),
                  VendorPanel(
                    title: 'Order items',
                    children: [
                      for (final line in vendorRows(d['lines']))
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              vendorText(line['name']),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            vendorPair('Quantity', line['quantity']),
                            vendorPair(
                              'Unit price',
                              vendorMoney(line['price']),
                            ),
                            vendorPair(
                              'Line total',
                              vendorMoney(line['total']),
                            ),
                            VendorBadge(vendorText(line['status'])),
                            const SizedBox(height: 14),
                          ],
                        ),
                    ],
                  ),
                  VendorPanel(
                    title: 'Customer & delivery address',
                    children: [
                      for (final key in ['name', 'email', 'phone'])
                        vendorPair(key, (d['customer'] as Map?)?[key]),
                      for (final entry in vendorObject(d['address']).entries)
                        if (entry.value is String &&
                            vendorText(entry.value).isNotEmpty)
                          vendorPair(entry.key, entry.value),
                    ],
                  ),
                  VendorPanel(
                    title: 'Order summary',
                    children: [
                      for (final pair in const [
                        ('subtotal', 'Subtotal'),
                        ('tax', 'Tax'),
                        ('shipping', 'Shipping'),
                        ('discount', 'Discount'),
                        ('total', 'Your order total'),
                      ])
                        vendorPair(pair.$2, vendorMoney(d[pair.$1])),
                      vendorPair(
                        'Ordered',
                        vendorDate(vendorText(d['createdAt'])),
                      ),
                      vendorPair('Payment method', d['paymentMethod']),
                    ],
                  ),
                  VendorPanel(
                    title: 'Fulfillment actions',
                    children: [
                      Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        children: [
                          for (final status in vendorFulfillmentActions(
                            vendorText(d['status']),
                            vendorText(d['paymentStatus']),
                          ))
                            OutlinedButton(
                              onPressed: state.busy || state.unknown
                                  ? null
                                  : () async {
                                      final reason = await vendorReason(
                                        context,
                                        '${status == 'Cancelled' ? 'Cancel your order items' : 'Mark $status'}?',
                                        required: status == 'Cancelled',
                                      );
                                      if (reason != null) {
                                        await ref
                                            .read(
                                              vendorMutationProvider(path)
                                                  .notifier,
                                            )
                                            .run('$path/status', 'PATCH', {
                                              'status': status,
                                              'expectedVersion': d['version'],
                                              'note': reason,
                                            });
                                      }
                                    },
                              child: Text(
                                {
                                  'Processing': 'Begin processing',
                                  'Shipped': 'Mark shipped',
                                  'OutForDelivery': 'Out for delivery',
                                  'Delivered': 'Mark delivered',
                                  'Cancelled': 'Cancel items',
                                }[status]!,
                              ),
                            ),
                        ],
                      ),
                      const Text(
                        'Shipment status is managed manually. Integrated courier tracking and return requests are unavailable.',
                      ),
                    ],
                  ),
                  if (d['invoiceAvailable'] == true)
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => DocumentScreen(
                            path: '/api/vendor/orders/$id/invoice',
                            title: 'Order invoice',
                          ),
                        ),
                      ),
                      icon: const Icon(AppIcons.document),
                      label: const Text('View invoice'),
                    ),
                  VendorPanel(
                    title: 'Order timeline',
                    children: [
                      for (final h in vendorRows(d['history']))
                        vendorPair(
                          '${vendorDate(vendorText(h['createdAt']))} · ${vendorText(h['status'])}',
                          h['note'],
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class VendorCalendarScreen extends ConsumerStatefulWidget {
  const VendorCalendarScreen({super.key, this.serviceId});
  final String? serviceId;
  @override
  ConsumerState<VendorCalendarScreen> createState() => _CalendarState();
}

class _CalendarState extends ConsumerState<VendorCalendarScreen> {
  DateTime month = DateTime.parse('${indiaToday().substring(0, 7)}-01');
  Map<String, dynamic> fields = {
    'from': indiaToday(),
    'to': indiaToday(),
    'serviceId': null,
    'startTime': null,
    'endTime': null,
    'status': 'Blocked',
    'notes': '',
  };
  final form = GlobalKey<FormState>();
  @override
  void initState() {
    super.initState();
    fields['serviceId'] = widget.serviceId;
  }

  @override
  Widget build(BuildContext context) {
    final query = DateFormat('yyyy-MM').format(month),
        provider = vendorDataProvider(
          vendorRead('/calendar', query: {'month': query}),
        ),
        catalog = vendorDataProvider(vendorRead('/catalog')),
        state = ref.watch(vendorMutationProvider('/availability'));
    return VendorScaffold(
      title: 'Calendar',
      child: ListView(
        padding: vendorPagePadding(context),
        children: [
          const VendorHeading(
            'Availability calendar',
            description: 'Make space for celebrations. Keep your schedule clear and current.',
          ),
          Wrap(
            spacing: 7,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed: () => setState(
                  () => month = DateTime(month.year, month.month - 1),
                ),
                icon: const Icon(AppIcons.back),
              ),
              Text(
                DateFormat('MMMM yyyy').format(month),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -.4,
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed: () => setState(
                  () => month = DateTime(month.year, month.month + 1),
                ),
                icon: const Icon(AppIcons.forward),
              ),
              TextButton(
                onPressed: () => ref.invalidate(provider),
                child: const Text('Refresh'),
              ),
            ],
          ),
          VendorAsync(
            value: ref.watch(provider),
            retry: () => ref.invalidate(provider),
            builder: (raw) {
              final d = vendorObject(raw),
                  slots = vendorRows(d['slots']),
                  bookings = vendorRows(d['bookings']),
                  days = DateTime(month.year, month.month + 1, 0).day,
                  offset = month.weekday % 7;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Wrap(
                    spacing: 16,
                    children: [
                      Text('Blocked'),
                      Text('Available'),
                      Text('Booked / reserved'),
                    ],
                  ),
                  VendorSurface(
                    padding: const EdgeInsets.all(12),
                    child: LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                          width: constraints.maxWidth,
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  for (final day in const [
                                    ('S', 'Sunday'),
                                    ('M', 'Monday'),
                                    ('T', 'Tuesday'),
                                    ('W', 'Wednesday'),
                                    ('T', 'Thursday'),
                                    ('F', 'Friday'),
                                    ('S', 'Saturday'),
                                  ])
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 12,
                                        ),
                                        child: Semantics(
                                          label: day.$2,
                                          excludeSemantics: true,
                                          child: Text(
                                            day.$1,
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 7,
                                      mainAxisSpacing: 3,
                                      crossAxisSpacing: 3,
                                      childAspectRatio:
                                          .75 /
                                          MediaQuery.textScalerOf(context)
                                              .scale(1),
                                    ),
                                itemCount: days + offset,
                                itemBuilder: (context, i) {
                                  if (i < offset) {
                                    return const SizedBox.shrink();
                                  }
                                  final day = i - offset + 1,
                                      date =
                                          '$query-${day.toString().padLeft(2, '0')}',
                                      selected = fields['from'] == date,
                                      daySlots = slots.where(
                                        (s) =>
                                            s['date'] == date &&
                                            (widget.serviceId == null ||
                                                s['serviceId'] ==
                                                    widget.serviceId ||
                                                s['serviceId'] == null),
                                      ),
                                      reserved = bookings.any(
                                        (b) => b['date'] == date,
                                      ),
                                      blocked = daySlots.any(
                                        (s) => s['status'] == 'Blocked',
                                      );
                                  return Semantics(
                                    label:
                                        '$date${blocked ? ', blocked' : ''}${reserved ? ', booking present' : ''}',
                                    button: true,
                                    selected: selected,
                                    child: OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        padding: EdgeInsets.zero,
                                        backgroundColor: selected
                                            ? Theme.of(context)
                                                  .colorScheme
                                                  .primary
                                                  .withValues(alpha: .15)
                                            : null,
                                      ),
                                      onPressed: () => setState(() {
                                        fields['from'] = date;
                                        fields['to'] = date;
                                      }),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            '$day',
                                            style: const TextStyle(
                                              fontSize: 12,
                                            ),
                                          ),
                                          if (reserved || blocked)
                                            Icon(
                                              reserved
                                                  ? AppIcons.calendar
                                                  : AppIcons.close,
                                              size: 10,
                                            ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (final s in slots.where(
                    (s) =>
                        widget.serviceId == null ||
                        s['serviceId'] == widget.serviceId ||
                        s['serviceId'] == null,
                  ))
                    vendorPair(
                      '${s['date']} · ${s['service'] ?? 'All services'}',
                      '${s['status']} ${vendorText(s['startTime'])} ${vendorText(s['endTime'])}',
                    ),
                  for (final b in bookings)
                    ListTile(
                      title: Text(vendorText(b['number'])),
                      subtitle: Text('${b['date']} · ${b['status']}'),
                      onTap: () => context.push('/vendor/bookings/${b['id']}'),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 21),
          Form(
            key: form,
            child: VendorPanel(
              title: 'Update availability',
              children: [
                VendorAsync(
                  value: ref.watch(catalog),
                  retry: () => ref.invalidate(catalog),
                  builder: (raw) {
                    final services = vendorRows(vendorObject(raw)['services']);
                    return DropdownButtonFormField<String>(
                      initialValue: fields['serviceId'] as String?,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Service (blank = all services)',
                      ),
                      items: [
                        const DropdownMenuItem<String>(
                          value: null,
                          child: Text('All services'),
                        ),
                        for (final s in services)
                          DropdownMenuItem(
                            value: vendorText(s['id']),
                            child: Text(vendorText(s['name'])),
                          ),
                      ],
                      onChanged: widget.serviceId != null
                          ? null
                          : (v) => setState(() => fields['serviceId'] = v),
                    );
                  },
                ),
                vendorField(
                  fields,
                  'from',
                  'From (YYYY-MM-DD)',
                  required: true,
                ),
                vendorField(
                  fields,
                  'to',
                  'To (YYYY-MM-DD)',
                  required: true,
                  fieldKey: ValueKey('to:${fields['to']}'),
                ),
                vendorField(fields, 'startTime', 'Start time (optional HH:mm)'),
                vendorField(fields, 'endTime', 'End time (optional HH:mm)'),
                vendorSelect(fields, 'status', 'Availability', [
                  'Available',
                  'Blocked',
                ]),
                vendorField(fields, 'notes', 'Notes', lines: 3, maxLength: 500),
                VendorMutationNotice(state),
                FilledButton(
                  onPressed: state.busy || state.unknown
                      ? null
                      : () async {
                          if (!form.currentState!.validate()) return;
                          final confirm = await vendorReason(
                            context,
                            'Save availability for ${fields['from']} – ${fields['to']}?',
                            required: false,
                          );
                          if (confirm == null) return;
                          final body = <String, Object?>{...fields};
                          for (final key in ['startTime', 'endTime']) {
                            if (body[key] == '') body[key] = null;
                          }
                          await ref
                              .read(
                                vendorMutationProvider('/availability')
                                    .notifier,
                              )
                              .run('/availability', 'PUT', body);
                        },
                  child: const Text('Save availability'),
                ),
                const Text(
                  'Existing accepted or confirmed bookings and reserved dates must be resolved before you can change availability.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class VendorPerformanceScreen extends ConsumerWidget {
  const VendorPerformanceScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = vendorDataProvider(
      vendorRead('/services/$id/performance'),
    );
    return VendorScaffold(
      title: 'Service performance',
      child: ListView(
        padding: vendorPagePadding(context),
        children: [
          const VendorHeading('Service performance'),
          VendorAsync(
            value: ref.watch(provider),
            retry: () => ref.invalidate(provider),
            builder: (raw) {
              final d = vendorObject(raw);
              return VendorPanel(
                title: 'Recorded activity',
                children: [
                  for (final field in const [
                    ('views', 'Views'),
                    ('enquiries', 'Enquiries'),
                    ('bookings', 'Bookings'),
                    ('revenue', 'Revenue'),
                    ('averageRating', 'Average rating'),
                    ('reviewCount', 'Review count'),
                  ])
                    if (d[field.$1] != null)
                      vendorPair(
                        field.$2,
                        field.$1 == 'revenue'
                            ? vendorMoney(d[field.$1])
                            : d[field.$1],
                      ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
