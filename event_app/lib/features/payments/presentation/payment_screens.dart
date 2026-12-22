import '../../../core/theme/app_icons.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/workspace_widgets.dart';
import '../../../core/utils/money_value.dart';
import '../../invoices/invoices_ui.dart';
import '../domain/payment_models.dart';
import 'payment_providers.dart';
import 'payment_controller.dart';

class PaymentSummaryScreen extends ConsumerStatefulWidget {
  const PaymentSummaryScreen({super.key, required this.target});
  final PaymentTarget target;
  @override
  ConsumerState<PaymentSummaryScreen> createState() =>
      _PaymentSummaryScreenState();
}

class _PaymentSummaryScreenState extends ConsumerState<PaymentSummaryScreen>
    with WidgetsBindingObserver {
  String mode = 'balance', custom = '';
  bool consent = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(paymentControllerProvider(widget.target).notifier).restore();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      ref.read(paymentControllerProvider(widget.target).notifier).restore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.target,
        state = ref.watch(paymentControllerProvider(target)),
        flow = ref.read(paymentControllerProvider(target).notifier);
    return WorkspaceScaffold(
      title: 'Secure Checkout',
      child: RefreshIndicator(
        onRefresh: () => flow.reconcile(),
        child: ListView(
          padding: const EdgeInsets.all(21),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const WorkspaceHeading(
              'Complete your payment',
              description: 'Your booking, your peace of mind.',
            ),
            WorkspaceAsync(
              value: ref.watch(paymentSummaryProvider(target)),
              retry: () => ref.invalidate(paymentSummaryProvider(target)),
              builder: (data) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  WorkspacePanel(
                    title: data.number,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: [
                            WorkspaceStatus(data.status),
                            WorkspaceStatus(data.paymentStatus),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (data.vendor.isNotEmpty) Text(data.vendor),
                        if (data.customer.isNotEmpty) Text(data.customer),
                        if (data.tax != null) MoneyRow('Taxes', data.tax),
                        if (data.discount != null)
                          MoneyRow('Discount', data.discount),
                        if (data.charges != null)
                          MoneyRow(
                            target.kind == 'booking'
                                ? 'Platform fee'
                                : 'Delivery charges',
                            data.charges,
                          ),
                        MoneyRow('Total amount', data.total),
                        MoneyRow('Already paid', data.paid),
                        if (data.advance != null)
                          MoneyRow('Required advance', data.advance),
                        MoneyRow(
                          'Remaining balance',
                          data.remaining,
                          emphasize: true,
                        ),
                        TextButton(
                          onPressed: () =>
                              context.push('/${target.kind}s/${target.id}'),
                          child: Text('View ${target.kind} details'),
                        ),
                      ],
                    ),
                  ),
                  if (data.refund != null)
                    WorkspacePanel(
                      title: 'Cancellation & refund terms',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final term in jsonRows(data.refund!['terms']))
                            Text(
                              '${term['service'] ?? ''}\n${term['cancellation'] ?? ''}\n${term['refund'] ?? ''}',
                            ),
                          if (data.refund!['eligible'] == true)
                            MoneyRow(
                              'Eligible refund amount',
                              MoneyValue.parse(data.refund!['amount']),
                            ),
                          if (jsonText(data.refund!['reason']).isNotEmpty)
                            Text(jsonText(data.refund!['reason'])),
                        ],
                      ),
                    ),
                  if (data.enabled && state.stage == PaymentStage.confirmed)
                    TextButton(
                      onPressed: flow.nextPayment,
                      child: const Text('Review remaining payment options'),
                    ),
                  if (data.enabled &&
                      !state.locked &&
                      state.stage != PaymentStage.confirmed)
                    WorkspacePanel(
                      title: 'Payment installment',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          DropdownButtonFormField<String>(
                            initialValue:
                                (mode == 'custom' && data.customAllowed) ||
                                    data.options.any((o) => o.mode == mode)
                                ? mode
                                : data.options.first.mode,
                            isExpanded: true,
                            items: [
                              for (final o in data.options)
                                DropdownMenuItem(
                                  value: o.mode,
                                  child: Text(
                                    o.label,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              if (data.customAllowed)
                                const DropdownMenuItem(
                                  value: 'custom',
                                  child: Text('Custom payment amount'),
                                ),
                            ],
                            onChanged: (v) => setState(() {
                              mode = v!;
                              consent = false;
                            }),
                          ),
                          if (mode != 'custom')
                            MoneyRow(
                              'Selected payment',
                              data.options
                                  .where((o) => o.mode == mode)
                                  .firstOrNull
                                  ?.amount,
                            ),
                          if (mode == 'custom')
                            TextFormField(
                              decoration: const InputDecoration(
                                labelText: 'Custom amount (INR)',
                                helperText: 'The server validates your amount against the outstanding balance.',
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              onChanged: (v) => setState(() {
                                custom = v.trim();
                                consent = false;
                              }),
                            ),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: consent,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: const Text(
                              'I accept the booking, cancellation and refund terms.',
                            ),
                            onChanged: (v) =>
                                setState(() => consent = v == true),
                          ),
                          FilledButton(
                            onPressed:
                                !consent ||
                                    (mode == 'custom' &&
                                        !RegExp(r'^\d{1,14}(\.\d{1,2})?$')
                                            .hasMatch(custom))
                                ? null
                                : () => flow.start(
                                    mode,
                                    mode == 'custom' ? custom : null,
                                  ),
                            child: const Text('Pay securely with Razorpay'),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            if (state.message.isNotEmpty)
              WorkspacePanel(
                child: Semantics(
                  liveRegion: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (state.busy) const LinearProgressIndicator(),
                      const SizedBox(height: 7),
                      Text(state.message),
                      if (state.stage == PaymentStage.unresolved)
                        TextButton(
                          onPressed: () => flow.start(mode, null, resume: true),
                          child: const Text('Reopen the same checkout'),
                        ),
                    ],
                  ),
                ),
              ),
            OutlinedButton(
              onPressed: state.busy ? null : flow.reconcile,
              child: const Text('Check server status'),
            ),
            TextButton(
              onPressed: () => context.push('/payments'),
              child: const Text('Payment history and receipts'),
            ),
          ],
        ),
      ),
    );
  }
}

class PaymentHistoryScreen extends ConsumerStatefulWidget {
  const PaymentHistoryScreen({super.key});
  @override
  ConsumerState<PaymentHistoryScreen> createState() =>
      _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends ConsumerState<PaymentHistoryScreen> {
  int page = 1;
  String status = '', from = '', to = '', query = '';
  @override
  Widget build(BuildContext context) {
    final q = (page: page, status: status, from: from, to: to, query: query),
        provider = paymentHistoryProvider(q);
    return WorkspaceScaffold(
      title: 'Payment History',
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(provider);
          await settleWorkspaceRefresh(ref.read(provider.future));
        },
        child: ListView(
          padding: const EdgeInsets.all(21),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const WorkspaceHeading(
              'Payment history',
              description: 'Your payments, clearly recorded.',
            ),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Booking or payment reference',
                suffixIcon: Icon(AppIcons.search),
              ),
              onSubmitted: (v) => setState(() {
                page = 1;
                query = v.trim();
              }),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: status,
              isExpanded: true,
              items: [
                for (final s in [
                  '',
                  'Pending',
                  'Processing',
                  'Success',
                  'Failed',
                  'Refunded',
                ])
                  DropdownMenuItem(
                    value: s,
                    child: Text(s.isEmpty ? 'All payment statuses' : s),
                  ),
              ],
              onChanged: (v) => setState(() {
                status = v!;
                page = 1;
              }),
            ),
            Wrap(
              spacing: 7,
              children: [
                for (final start in [true, false])
                  TextButton.icon(
                    icon: const Icon(AppIcons.calendar, size: 16),
                    label: Text(
                      (start ? from : to).isEmpty
                          ? (start ? 'From date' : 'To date')
                          : start
                          ? from
                          : to,
                    ),
                    onPressed: () async {
                      final d = await showDatePicker(
                        context: context,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                        initialDate: DateTime.now(),
                      );
                      if (d != null) {
                        setState(() {
                          final value = d.toIso8601String().split('T').first;
                          if (start) {
                            from = value;
                          } else {
                            to = value;
                          }
                          page = 1;
                        });
                      }
                    },
                  ),
                TextButton(
                  onPressed: () => setState(() {
                    from = '';
                    to = '';
                    page = 1;
                  }),
                  child: const Text('Clear dates'),
                ),
              ],
            ),
            WorkspaceAsync(
              value: ref.watch(provider),
              retry: () => ref.invalidate(provider),
              builder: (data) => Column(
                children: [
                  if (data.rows.isEmpty)
                    const WorkspacePanel(child: Text('No payments recorded.')),
                  for (final p in data.rows)
                    WorkspacePanel(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(p.reference),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${p.booking} · ${workspaceDate(p.date)}'),
                            Text(
                              '${p.currency} ${p.amount?.decimal ?? 'Unavailable'} · ${p.method}',
                            ),
                            WorkspaceStatus(p.status),
                          ],
                        ),
                        trailing: const Icon(AppIcons.forward),
                        onTap: () => context.push('/payments/${p.id}'),
                      ),
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: page > 1
                            ? () => setState(() => page--)
                            : null,
                        child: const Text('Previous'),
                      ),
                      Text('Page $page'),
                      TextButton(
                        onPressed: data.hasMore
                            ? () => setState(() => page++)
                            : null,
                        child: const Text('Next'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () => context.push('/refunds'),
              child: const Text('Refund requests'),
            ),
          ],
        ),
      ),
    );
  }
}

class TransactionScreen extends ConsumerWidget {
  const TransactionScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) => WorkspaceScaffold(
    title: 'Transaction Details',
    commerce: true,
    child: ListView(
      padding: const EdgeInsets.all(21),
      children: [
        WorkspaceAsync(
          value: ref.watch(transactionProvider(id)),
          retry: () => ref.invalidate(transactionProvider(id)),
          builder: (data) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WorkspaceHeading(
                data.payment.reference,
                description: workspaceDate(data.payment.date),
              ),
              WorkspacePanel(
                title: 'Payment details',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    WorkspaceStatus(data.payment.status),
                    Text(
                      '${data.payment.currency} ${data.payment.amount?.decimal ?? 'Unavailable'}',
                    ),
                    Text('Method: ${data.payment.method}'),
                    Text('Booking: ${data.payment.booking}'),
                    if (data.payment.bookingId.isNotEmpty)
                      TextButton(
                        onPressed: () =>
                            context.push('/bookings/${data.payment.bookingId}'),
                        child: const Text('View booking'),
                      ),
                    if (data.payment.receiptAvailable)
                      FilledButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => DocumentScreen(
                              path: '/api/customer/payments/$id/receipt.pdf',
                              title: 'Payment receipt',
                            ),
                          ),
                        ),
                        child: const Text('View / share receipt'),
                      ),
                  ],
                ),
              ),
              WorkspacePanel(
                title: 'Transaction timeline',
                child: Column(
                  children: [
                    for (final t in data.transactions)
                      ListTile(
                        title: Text(jsonText(t['type'])),
                        subtitle: Text(workspaceDate(jsonText(t['createdAt']))),
                        trailing: WorkspaceStatus(jsonText(t['status'])),
                      ),
                  ],
                ),
              ),
              WorkspacePanel(
                title: 'Refund history',
                child: Column(
                  children: [
                    if (data.refunds.isEmpty)
                      const Text('No refunds recorded.'),
                    for (final r in data.refunds)
                      ListTile(
                        title: Text(
                          workspaceMoney(MoneyValue.parse(r['amount'])),
                        ),
                        subtitle: Text(workspaceDate(jsonText(r['createdAt']))),
                        trailing: WorkspaceStatus(jsonText(r['status'])),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class RefundsScreen extends ConsumerStatefulWidget {
  const RefundsScreen({super.key});
  @override
  ConsumerState<RefundsScreen> createState() => _RefundsScreenState();
}

class _RefundsScreenState extends ConsumerState<RefundsScreen> {
  int page = 1;
  @override
  Widget build(BuildContext context) => WorkspaceScaffold(
    title: 'Refund Requests',
    child: RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(refundsProvider(page));
        await settleWorkspaceRefresh(ref.read(refundsProvider(page).future));
      },
      child: ListView(
        padding: const EdgeInsets.all(21),
        children: [
          WorkspaceAsync(
            value: ref.watch(refundsProvider(page)),
            retry: () => ref.invalidate(refundsProvider(page)),
            builder: (data) => Column(
              children: [
                if (jsonRows(data['rows']).isEmpty)
                  const WorkspacePanel(child: Text('No refund requests.')),
                for (final r in jsonRows(data['rows']))
                  WorkspacePanel(
                    child: ListTile(
                      title: Text(jsonText(r['booking'])),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(workspaceMoney(MoneyValue.parse(r['amount']))),
                          Text(jsonText(r['reason'])),
                          Text(jsonText(r['decisionReason'])),
                          Text(workspaceDate(jsonText(r['createdAt']))),
                          WorkspaceStatus(jsonText(r['status'])),
                        ],
                      ),
                      onTap: () =>
                          context.push('/bookings/${recordId(r['bookingId'])}'),
                    ),
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: page > 1 ? () => setState(() => page--) : null,
                      child: const Text('Previous'),
                    ),
                    TextButton(
                      onPressed: page * 20 < int.parse('${data['total']}')
                          ? () => setState(() => page++)
                          : null,
                      child: const Text('Next'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
