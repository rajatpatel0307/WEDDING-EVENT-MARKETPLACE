import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../core/presentation/app_feedback.dart';

import '../vendor_workspace.dart';
import 'vendor_providers.dart';
import 'vendor_widgets.dart';
import 'vendor_media.dart';

class VendorCatalogScreen extends ConsumerStatefulWidget {
  const VendorCatalogScreen({super.key, this.inventory = false});
  final bool inventory;
  @override
  ConsumerState<VendorCatalogScreen> createState() => _CatalogState();
}

class _CatalogState extends ConsumerState<VendorCatalogScreen> {
  int page = 1;
  String search = '', approval = '', sort = 'updated';
  @override
  Widget build(BuildContext context) {
    final provider = vendorDataProvider(
      vendorRead(
        '/services',
        query: {'page': page, 'q': search, 'approval': approval, 'sort': sort},
      ),
    );
    return VendorScaffold(
      title: widget.inventory ? 'Inventory' : 'All Services',
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(provider);
          await settleWorkspaceRefresh(ref.read(provider.future));
        },
        child: ListView(
          padding: vendorPagePadding(context),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            VendorHeading(
              widget.inventory ? 'Inventory' : 'All Services',
              description: widget.inventory
                  ? 'Selling stock uses the same service listings and purchase reservations.'
                  : 'Manage your services, selling products and booking offers in one catalogue.',
            ),
            VendorPanel(
              title: 'Find a service',
              icon: AppIcons.search,
              children: [
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Search services',
                    prefixIcon: Icon(AppIcons.search),
                  ),
                  onSubmitted: (v) => setState(() {
                    search = v;
                    page = 1;
                  }),
                ),
                ExpansionTile(
                  title: const Text(
                    'Filters & sorting',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                  leading: const Icon(AppIcons.filter, size: 17),
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(top: 12),
                  shape: const Border(),
                  collapsedShape: const Border(),
                  children: [
                    VendorResponsiveGrid(
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: approval,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Approval status',
                          ),
                          items: [
                            for (final status in [
                              '',
                              'Draft',
                              'Pending',
                              'UnderReview',
                              'Approved',
                              'Rejected',
                              'Suspended',
                            ])
                              DropdownMenuItem(
                                value: status,
                                child: Text(
                                  status.isEmpty ? 'All statuses' : status,
                                ),
                              ),
                          ],
                          onChanged: (v) => setState(() {
                            approval = v!;
                            page = 1;
                          }),
                        ),
                        DropdownButtonFormField<String>(
                          initialValue: sort,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Sort by',
                          ),
                          items: [
                            for (final pair in const [
                              ('updated', 'Recently updated'),
                              ('newest', 'Newest'),
                              ('oldest', 'Oldest'),
                              ('priceAsc', 'Price: low to high'),
                              ('priceDesc', 'Price: high to low'),
                              ('bookings', 'Bookings'),
                              ('rating', 'Rating'),
                            ])
                              DropdownMenuItem(
                                value: pair.$1,
                                child: Text(pair.$2),
                              ),
                          ],
                          onChanged: (v) => setState(() {
                            sort = v!;
                            page = 1;
                          }),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                const VendorExportButton(),
                OutlinedButton(
                  onPressed: () => context.push('/vendor/inventory'),
                  child: const Text('Inventory'),
                ),
                OutlinedButton(
                  onPressed: () => context.push('/vendor/packages'),
                  child: const Text('Service Packages'),
                ),
              ],
            ),
            VendorAsync(
              value: ref.watch(provider),
              retry: () => ref.invalidate(provider),
              builder: (raw) {
                final data = VendorPage.fromJson(vendorObject(raw));
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (data.canCreate)
                      FilledButton(
                        onPressed: () => context.push('/vendor/services/new'),
                        child: const Text('Add Service / Product'),
                      ),
                    const SizedBox(height: 18),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${data.total} ${widget.inventory ? (data.total == 1 ? 'inventory listing' : 'inventory listings') : (data.total == 1 ? 'service' : 'services')}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (data.rows.isEmpty)
                      vendorEmpty(
                        'Add a service or adjust your filters to find your listings.',
                      ),
                    VendorResponsiveGrid(
                      columns: 3,
                      minWidth: 280,
                      children: [
                        for (final row in data.rows)
                          VendorPanel(
                            title: vendorText(row['name']),
                            children: [
                              if (row['image'] is String)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: CachedNetworkImage(
                                    imageUrl: row['image'] as String,
                                    height: 130,
                                    fit: BoxFit.cover,
                                    errorWidget: (_, _, _) =>
                                        const SizedBox(height: 40),
                                  ),
                                ),
                              const SizedBox(height: 10),
                              VendorBadge(vendorText(row['status'])),
                              vendorPair('Category', row['category']),
                              vendorPair(
                                'Starting price',
                                vendorMoney(row['price']),
                              ),
                              vendorPair(
                                'Active',
                                vendorFlag(row['active']) ? 'Yes' : 'No',
                              ),
                              vendorPair('Bookings', row['bookings']),
                              vendorPair('Rating', row['rating']),
                              vendorPair('Location', row['location']),
                              if (widget.inventory)
                                VendorInventoryCard(id: vendorText(row['id'])),
                              Wrap(
                                spacing: 7,
                                children: [
                                  OutlinedButton(
                                    onPressed: () => context.push(
                                      '/vendor/services/${row['id']}',
                                    ),
                                    child: const Text('View service'),
                                  ),
                                  if ((row['actions'] as Map?)?['edit'] == true)
                                    OutlinedButton(
                                      onPressed: () => context.push(
                                        '/vendor/services/${row['id']}/edit',
                                      ),
                                      child: Text(
                                        widget.inventory
                                            ? 'Edit inventory'
                                            : 'Edit',
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                      ],
                    ),
                    VendorPager(
                      data: data,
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

class VendorInventoryCard extends ConsumerWidget {
  const VendorInventoryCard({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = vendorDataProvider(vendorRead('/services/$id'));
    return VendorAsync(
      value: ref.watch(p),
      retry: () => ref.invalidate(p),
      builder: (raw) {
        final sell = (vendorObject(raw)['offer'] as Map?)?['sell'] as Map?;
        return sell == null
            ? const Text('No selling inventory for this listing.')
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  vendorPair('SKU', sell['sku']),
                  vendorPair('Stock', sell['stock']),
                  VendorBadge(sell['stock'] == 0 ? 'Out of stock' : 'In stock'),
                  const Text(
                    'Unpaid orders may reserve part of this stock. Refresh before changing stock.',
                  ),
                ],
              );
      },
    );
  }
}

class VendorServiceScreen extends ConsumerWidget {
  const VendorServiceScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = '/services/$id',
        provider = vendorDataProvider(vendorRead(path)),
        state = ref.watch(vendorMutationProvider(path));
    return VendorScaffold(
      title: 'Service details',
      actions: [
        IconButton(
          tooltip: 'Refresh service',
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
                  actions = vendorObject(d['actions']),
                  offer = d['offer'] as Map?;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  VendorHeading(
                    vendorText(d['name']),
                    description: vendorText(d['shortDescription']),
                  ),
                  VendorBadge(vendorText(d['status'])),
                  for (final image in vendorRows(d['images']))
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: CachedNetworkImage(
                        imageUrl: vendorText(image['url']),
                        height: 180,
                        fit: BoxFit.cover,
                        errorWidget: (_, _, _) => const SizedBox(height: 30),
                      ),
                    ),
                  VendorPanel(
                    title: 'Overview',
                    children: [
                      Text(vendorText(d['description'])),
                      vendorPair('Starting price', vendorMoney(d['price'])),
                      vendorPair('Offer type', offer?['type'] ?? 'Booking'),
                      if (d['rejectionReason'] != null)
                        vendorPair('Rejection reason', d['rejectionReason']),
                      if (d['adminNote'] != null)
                        vendorPair('Administrator note', d['adminNote']),
                    ],
                  ),
                  if (offer?['sell'] is Map) VendorInventoryCard(id: id),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      if (actions['edit'] == true)
                        OutlinedButton(
                          onPressed: state.busy || state.unknown
                              ? null
                              : () => context.push('/vendor/services/$id/edit'),
                          child: const Text('Edit service'),
                        ),
                      OutlinedButton(
                        onPressed: () =>
                            context.push('/vendor/services/$id/media'),
                        child: const Text('Images & media'),
                      ),
                      OutlinedButton(
                        onPressed: () =>
                            context.push('/vendor/services/$id/packages'),
                        child: const Text('Packages'),
                      ),
                      OutlinedButton(
                        onPressed: () =>
                            context.push('/vendor/services/$id/availability'),
                        child: const Text('Availability'),
                      ),
                      OutlinedButton(
                        onPressed: () =>
                            context.push('/vendor/services/$id/performance'),
                        child: const Text('Performance'),
                      ),
                      if (actions['submit'] == true)
                        FilledButton(
                          onPressed: state.busy || state.unknown
                              ? null
                              : () async {
                                  final reason = await vendorReason(
                                    context,
                                    'Submit for administrator approval?',
                                    required: false,
                                  );
                                  if (reason != null) {
                                    await ref
                                        .read(
                                          vendorMutationProvider(path).notifier,
                                        )
                                        .run('$path/submit', 'POST', {
                                          'expectedUpdatedAt': d['updatedAt'],
                                        });
                                  }
                                },
                          child: const Text('Submit for approval'),
                        ),
                      if (actions['activate'] == true)
                        OutlinedButton(
                          onPressed: state.busy || state.unknown
                              ? null
                              : () async {
                                  final reason = await vendorReason(
                                    context,
                                    vendorFlag(d['active'])
                                        ? 'Deactivate service?'
                                        : 'Activate service?',
                                    required: false,
                                  );
                                  if (reason != null) {
                                    await ref
                                        .read(
                                          vendorMutationProvider(path).notifier,
                                        )
                                        .run('$path/active', 'PATCH', {
                                          'expectedUpdatedAt': d['updatedAt'],
                                          'active': !vendorFlag(d['active']),
                                        });
                                  }
                                },
                          child: Text(
                            vendorFlag(d['active']) ? 'Deactivate' : 'Activate',
                          ),
                        ),
                      if (actions['duplicate'] == true)
                        OutlinedButton(
                          onPressed: state.busy || state.unknown
                              ? null
                              : () async {
                                  final reason = await vendorReason(
                                    context,
                                    'Duplicate as a new draft?',
                                    required: false,
                                  );
                                  if (reason != null) {
                                    final result = await ref
                                        .read(
                                          vendorMutationProvider(path).notifier,
                                        )
                                        .run('$path/duplicate', 'POST', {});
                                    if (result != null && context.mounted) {
                                      context.push(
                                        '/vendor/services/${result['id']}',
                                      );
                                    }
                                  }
                                },
                          child: const Text('Duplicate'),
                        ),
                      if (actions['delete'] == true)
                        TextButton(
                          onPressed: state.busy || state.unknown
                              ? null
                              : () async {
                                  final reason = await vendorReason(
                                    context,
                                    'Delete this unused draft?',
                                    required: false,
                                  );
                                  if (reason != null) {
                                    final result = await ref
                                        .read(
                                          vendorMutationProvider(path).notifier,
                                        )
                                        .run(path, 'DELETE', {
                                          'expectedUpdatedAt': d['updatedAt'],
                                        });
                                    if (result != null && context.mounted) {
                                      context.go('/vendor/services');
                                    }
                                  }
                                },
                          child: const Text('Delete draft'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 21),
                  VendorPanel(
                    title: 'Location',
                    children: [
                      for (final pair in const [
                        ('address', 'Address'),
                        ('city', 'City'),
                        ('state', 'State'),
                        ('country', 'Country'),
                        ('zip', 'Postal code'),
                        ('mode', 'Location mode'),
                      ])
                        vendorPair(pair.$2, (d['location'] as Map?)?[pair.$1]),
                    ],
                  ),
                  VendorPanel(
                    title: 'Terms & policies',
                    children: [
                      for (final pair in const [
                        ('cancellation', 'Cancellation'),
                        ('refund', 'Refund'),
                        ('rescheduling', 'Rescheduling'),
                        ('terms', 'Terms'),
                      ])
                        vendorPair(pair.$2, (d['policies'] as Map?)?[pair.$1]),
                    ],
                  ),
                  VendorPanel(
                    title: 'Service items',
                    children: [
                      for (final item in vendorRows(d['items']))
                        vendorPair(
                          vendorText(item['name']),
                          '${vendorText(item['quantity'])} ${vendorText(item['unit'])} · ${vendorMoney(item['price'])}',
                        ),
                    ],
                  ),
                  VendorPanel(
                    title: 'Approval history',
                    children: [
                      for (final row in vendorRows(d['approvalHistory']))
                        vendorPair(
                          vendorDate(vendorText(row['createdAt'])),
                          '${vendorText(row['status'] ?? row['toStatus'])} ${vendorText(row['reason'])}',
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

class VendorServiceEditor extends ConsumerStatefulWidget {
  const VendorServiceEditor({super.key, this.id});
  final String? id;
  @override
  ConsumerState<VendorServiceEditor> createState() => _ServiceEditorState();
}

class _ServiceEditorState extends ConsumerState<VendorServiceEditor> {
  Map<String, dynamic>? draft;
  int step = 0;
  bool dirty = false;
  String validation = '';
  final form = GlobalKey<FormState>();
  static const steps = [
    'Basic information',
    'Category details',
    'Pricing',
    'Service items',
    'Images & media',
    'Location',
    'Availability',
    'Terms & policies',
    'Preview',
  ];
  @override
  Widget build(BuildContext context) {
    ref.listen(vendorIdentityProvider, (_, _) {
      draft = null;
      dirty = false;
    });
    final path = '/services${widget.id == null ? '' : '/${widget.id}'}',
        state = ref.watch(vendorMutationProvider(path)),
        metadata = vendorDataProvider(vendorRead('/services/metadata'));
    return VendorFormGuard(
      dirty: dirty,
      busy: state.busy,
      child: VendorScaffold(
        title: widget.id == null ? 'Add Service' : 'Edit service',
        actions: [
          if (widget.id != null)
            IconButton(
              tooltip: 'Reload current server version',
              onPressed: state.busy
                  ? null
                  : () {
                      setState(() {
                        draft = null;
                        dirty = false;
                      });
                      ref.invalidate(vendorDataProvider(vendorRead(path)));
                    },
              icon: const Icon(AppIcons.refresh),
            ),
        ],
        child: ListView(
          padding: vendorPagePadding(context),
          children: [
            const VendorHeading(
              'Service editor',
              description: 'Save a draft, add images and submit for approval. Approved listing edits require a new review.',
            ),
            VendorAsync(
              value: ref.watch(metadata),
              retry: () => ref.invalidate(metadata),
              builder: (raw) {
                final meta = vendorObject(raw);
                if (widget.id != null && draft == null) {
                  final p = vendorDataProvider(vendorRead(path));
                  return VendorAsync(
                    value: ref.watch(p),
                    retry: () => ref.invalidate(p),
                    builder: (value) {
                      final loaded = vendorObject(value);
                      if ((loaded['actions'] as Map?)?['edit'] != true) {
                        return vendorEmpty(
                          'This listing cannot be edited during review or suspension.',
                        );
                      }
                      draft = normalize(loaded);
                      return editor(meta, path, state);
                    },
                  );
                }
                draft ??= VendorListingDraft.blank();
                return editor(meta, path, state);
              },
            ),
          ],
        ),
      ),
    );
  }

  Map<String, dynamic> normalize(Map<String, dynamic> loaded) {
    final blank = VendorListingDraft.blank(),
        doc = vendorObject(jsonDecode(jsonEncode(loaded)));
    for (final key in blank.keys) {
      if (doc[key] == null) {
        doc[key] = blank[key];
      } else if (blank[key] is Map && doc[key] is Map) {
        doc[key] = <String, dynamic>{
          ...blank[key] as Map<String, dynamic>,
          ...doc[key] as Map<String, dynamic>,
        };
      }
    }
    (doc['seo'] as Map<String, dynamic>)['slug'] =
        doc['slug'] ?? (doc['seo'] as Map)['slug'];
    doc['items'] = [
      for (final item in vendorRows(doc['items']))
        {
          for (final key in [
            'name',
            'description',
            'quantity',
            'unit',
            'price',
            'included',
          ])
            if (item.containsKey(key))
              key: key == 'included'
                  ? vendorFlag(item[key])
                  : key == 'price' || key == 'quantity'
                  ? num.tryParse('${item[key]}') ?? 0
                  : item[key],
        },
    ];
    return doc;
  }

  Widget editor(
    Map<String, dynamic> meta,
    String path,
    VendorMutationState state,
  ) {
    final d = draft!,
        categories = vendorRows(meta['categories']),
        pricing = vendorObject(d['pricing']),
        location = vendorObject(d['location']),
        availability = vendorObject(d['availability']),
        policies = vendorObject(d['policies']),
        seo = vendorObject(d['seo']);
    final category = categories
        .where((c) => c['id'] == d['categoryId'])
        .firstOrNull;
    final templates = (meta['templates'] as Map?)?[category?['name']];
    return Form(
      key: form,
      onChanged: () {
        if (!dirty) setState(() => dirty = true);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(value: (step + 1) / steps.length),
          const SizedBox(height: 14),
          Text(
            'Step ${step + 1} of ${steps.length} · ${steps[step]}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 14),
          AbsorbPointer(
            absorbing:
                state.busy ||
                state.unknown ||
                (widget.id == null && meta['canCreate'] != true),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (step == 0)
                  VendorPanel(
                    title: steps[step],
                    children: [
                      vendorField(
                        d,
                        'name',
                        'Service name',
                        required: true,
                        maxLength: 200,
                      ),
                      vendorField(
                        d,
                        'shortDescription',
                        'Short description',
                        lines: 2,
                        maxLength: 500,
                      ),
                      vendorField(
                        d,
                        'description',
                        'Description',
                        lines: 5,
                        maxLength: 10000,
                      ),
                      DropdownButtonFormField<int>(
                        initialValue:
                            categories.any((c) => c['id'] == d['categoryId'])
                            ? d['categoryId'] as int?
                            : null,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                        ),
                        items: [
                          for (final c in categories)
                            DropdownMenuItem(
                              value: c['id'] as int,
                              child: Text(vendorText(c['name'])),
                            ),
                        ],
                        onChanged: (v) => setState(() {
                          if (d['categoryId'] != v) {
                            d['attributes'] = <String, dynamic>{};
                            d['subcategoryId'] = null;
                            d['offer'] = null;
                          }
                          d['categoryId'] = v;
                          dirty = true;
                        }),
                      ),
                      DropdownButtonFormField<int>(
                        key: ValueKey(d['categoryId']),
                        initialValue:
                            vendorRows(meta['subcategories']).any(
                              (c) =>
                                  c['id'] == d['subcategoryId'] &&
                                  c['categoryId'] == d['categoryId'],
                            )
                            ? d['subcategoryId'] as int?
                            : null,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Subcategory (optional)',
                        ),
                        items: [
                          for (final c in vendorRows(
                            meta['subcategories'],
                          ).where((c) => c['categoryId'] == d['categoryId']))
                            DropdownMenuItem(
                              value: c['id'] as int,
                              child: Text(vendorText(c['name'])),
                            ),
                        ],
                        onChanged: (v) => d['subcategoryId'] = v,
                      ),
                      vendorSelect(d, 'serviceType', 'Service type', [
                        'On site',
                        'Rental',
                        'Sale',
                        'Digital',
                        'Hybrid',
                      ]),
                      vendorField(
                        seo,
                        'slug',
                        'URL slug',
                        required: true,
                        maxLength: 200,
                      ),
                      vendorField(seo, 'title', 'SEO title', maxLength: 200),
                      vendorField(
                        seo,
                        'description',
                        'SEO description',
                        maxLength: 500,
                      ),
                      vendorField(
                        seo,
                        'keywords',
                        'SEO keywords',
                        maxLength: 500,
                      ),
                    ],
                  ),
                if (step == 1)
                  VendorPanel(
                    title: steps[step],
                    children: [
                      if (templates == null)
                        const Text('Choose a category first.'),
                      for (final f in vendorRows(templates))
                        attribute(vendorObject(d['attributes']), f),
                    ],
                  ),
                if (step == 2) ...[
                  VendorPanel(
                    title: 'Sell & Book',
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue:
                            (d['offer'] as Map?)?['type'] as String? ?? '',
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Listing offer',
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text('Legacy service pricing'),
                          ),
                          if (vendorFlag(category?['sellEnabled']))
                            const DropdownMenuItem(
                              value: 'Sell',
                              child: Text('Sell'),
                            ),
                          if (vendorFlag(category?['bookEnabled']))
                            const DropdownMenuItem(
                              value: 'Book',
                              child: Text('Book'),
                            ),
                          if (vendorFlag(category?['sellEnabled']) &&
                              vendorFlag(category?['bookEnabled']))
                            const DropdownMenuItem(
                              value: 'Both',
                              child: Text('Sell & Book'),
                            ),
                        ],
                        onChanged: (v) => setState(() {
                          if (v == '') {
                            d['offer'] = null;
                          } else {
                            final current = d['offer'] as Map?;
                            d['offer'] = {
                              'type': v,
                              if (v != 'Book')
                                'sell':
                                    current?['sell'] ??
                                    {
                                      'price': 1,
                                      'stock': 0,
                                      'minimum': 1,
                                      'maximum': null,
                                      'sku': '',
                                      'available': true,
                                      'shippingRequired': true,
                                      'weight': 0,
                                      'shippingAmount': 0,
                                    },
                              if (v != 'Sell')
                                'book':
                                    current?['book'] ??
                                    {
                                      'price': 1,
                                      'capacity': 1,
                                      'minimum': 1,
                                      'maximum': 1,
                                      'mode': 'Scheduled',
                                      'duration': 'Daily',
                                      'durationMinutes': 1440,
                                      'startDate': null,
                                      'endDate': null,
                                      'slots': <Map<String, dynamic>>[],
                                      'advance': 0,
                                      'cancellation': '',
                                      'refund': '',
                                      'instructions': '',
                                      'available': true,
                                    },
                            };
                          }
                          dirty = true;
                        }),
                      ),
                      if ((d['offer'] as Map?)?['sell'] is Map)
                        sellFields(vendorObject((d['offer'] as Map)['sell'])),
                      if ((d['offer'] as Map?)?['book'] is Map)
                        bookFields(vendorObject((d['offer'] as Map)['book'])),
                    ],
                  ),
                  VendorPanel(
                    title: 'Pricing',
                    children: [
                      vendorSelect(pricing, 'unit', 'Pricing unit', [
                        'Per Event',
                        'Per Day',
                        'Per Hour',
                        'Per Plate',
                        'Per Person',
                        'Per KM',
                        'Per Vehicle',
                        'Per Item',
                        'Custom',
                      ]),
                      for (final f in const [
                        ('basePrice', 'Base price'),
                        ('unitPrice', 'Unit price'),
                        ('minimumPrice', 'Minimum price'),
                        ('maximumPrice', 'Maximum price'),
                        ('minimumQuantity', 'Minimum quantity'),
                        ('maximumQuantity', 'Maximum quantity'),
                        ('discount', 'Discount (%)'),
                        ('taxRate', 'Tax rate (%)'),
                        ('additionalCharges', 'Additional charges'),
                        ('specialPrice', 'Special price'),
                        ('weekendPrice', 'Weekend price'),
                        ('seasonalPrice', 'Seasonal price'),
                      ])
                        vendorField(pricing, f.$1, f.$2, number: true),
                      vendorField(
                        pricing,
                        'seasonalFrom',
                        'Seasonal start (YYYY-MM-DD)',
                      ),
                      vendorField(
                        pricing,
                        'seasonalTo',
                        'Seasonal end (YYYY-MM-DD)',
                      ),
                    ],
                  ),
                ],
                if (step == 3)
                  VendorPanel(
                    title: 'Service items',
                    children: [
                      for (final item in vendorRows(d['items']).indexed)
                        VendorPanel(
                          key: ObjectKey(item.$2),
                          title: 'Item ${item.$1 + 1}',
                          children: [
                            vendorField(
                              item.$2,
                              'name',
                              'Item name',
                              required: true,
                              maxLength: 200,
                            ),
                            vendorField(
                              item.$2,
                              'description',
                              'Description',
                              maxLength: 500,
                            ),
                            vendorField(
                              item.$2,
                              'quantity',
                              'Quantity',
                              number: true,
                            ),
                            vendorField(item.$2, 'unit', 'Unit', maxLength: 50),
                            vendorField(
                              item.$2,
                              'price',
                              'Price',
                              number: true,
                            ),
                            SwitchListTile(
                              title: const Text('Included'),
                              value: vendorFlag(item.$2['included']),
                              onChanged: (v) =>
                                  setState(() => item.$2['included'] = v),
                            ),
                            TextButton(
                              onPressed: () => setState(() {
                                (d['items'] as List).removeAt(item.$1);
                                dirty = true;
                              }),
                              child: const Text('Remove item'),
                            ),
                          ],
                        ),
                      OutlinedButton(
                        onPressed: () => setState(() {
                          (d['items'] as List).add({
                            'name': '',
                            'description': '',
                            'quantity': 1,
                            'unit': '',
                            'price': 0,
                            'included': true,
                          });
                          dirty = true;
                        }),
                        child: const Text('Add item'),
                      ),
                    ],
                  ),
                if (step == 4)
                  VendorPanel(
                    title: 'Images & media',
                    children: [
                      Text(
                        widget.id == null
                            ? 'Save this draft first, then add images from its Media Library. At least one image is required before submission.'
                            : 'Manage existing listing images in the Media Library. Save any pending form edits before leaving.',
                      ),
                      if (widget.id != null)
                        OutlinedButton(
                          onPressed: () => context.push(
                            '/vendor/services/${widget.id}/media',
                          ),
                          child: const Text('Manage images'),
                        ),
                    ],
                  ),
                if (step == 5)
                  VendorPanel(
                    title: 'Location & service coverage',
                    children: [
                      for (final f in const [
                        ('address', 'Address'),
                        ('city', 'City'),
                        ('state', 'State'),
                        ('country', 'Country'),
                        ('zip', 'Postal code'),
                      ])
                        vendorField(location, f.$1, f.$2, maxLength: 300),
                      vendorCoordinate(location, 'latitude', 'Latitude', 90),
                      vendorCoordinate(location, 'longitude', 'Longitude', 180),
                      vendorCsvField(
                        location,
                        'cities',
                        'Service cities (comma separated)',
                      ),
                      vendorCsvField(
                        location,
                        'postalCodes',
                        'Postal codes (comma separated)',
                      ),
                      vendorSelect(location, 'mode', 'Service location', [
                        'Vendor location',
                        'Customer location',
                        'Both',
                        'Service area',
                      ]),
                      vendorField(
                        location,
                        'radiusKm',
                        'Service radius (KM)',
                        number: true,
                      ),
                      vendorField(
                        location,
                        'travelCharge',
                        'Travel charge',
                        number: true,
                      ),
                      vendorField(
                        location,
                        'minimumOrderValue',
                        'Minimum order value',
                        number: true,
                      ),
                      for (final l in vendorRows(meta['locations']))
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            '${vendorText(l['address'])}, ${vendorText(l['city'])}',
                          ),
                          value: (location['vendorLocationIds'] as List? ?? [])
                              .contains(l['id']),
                          onChanged: (v) => setState(() {
                            final ids = location.putIfAbsent(
                              'vendorLocationIds',
                              () => <String>[],
                            ) as List;
                            if (v == true) {
                              ids.add(l['id']);
                            } else {
                              ids.remove(l['id']);
                            }
                            dirty = true;
                          }),
                        ),
                    ],
                  ),
                if (step == 6)
                  VendorPanel(
                    title: 'Working hours',
                    children: [
                      Wrap(
                        spacing: 6,
                        children: [
                          for (final day in const [
                            (0, 'Sun'),
                            (1, 'Mon'),
                            (2, 'Tue'),
                            (3, 'Wed'),
                            (4, 'Thu'),
                            (5, 'Fri'),
                            (6, 'Sat'),
                          ])
                            FilterChip(
                              label: Text(day.$2),
                              selected: (availability['days'] as List).contains(
                                day.$1,
                              ),
                              onSelected: (v) => setState(() {
                                final days = availability['days'] as List;
                                if (v) {
                                  days.add(day.$1);
                                } else {
                                  days.remove(day.$1);
                                }
                                dirty = true;
                              }),
                            ),
                        ],
                      ),
                      vendorField(availability, 'start', 'Start time (HH:mm)'),
                      vendorField(availability, 'end', 'End time (HH:mm)'),
                      vendorField(
                        availability,
                        'advanceDays',
                        'Advance days',
                        number: true,
                        integer: true,
                      ),
                      vendorField(
                        availability,
                        'noticeHours',
                        'Notice hours',
                        number: true,
                        integer: true,
                      ),
                      const Text(
                        'Date blocking and reservations remain in the shared availability calendar.',
                      ),
                    ],
                  ),
                if (step == 7)
                  VendorPanel(
                    title: 'Terms & policies',
                    children: [
                      for (final f in const [
                        ('cancellation', 'Cancellation policy'),
                        ('refund', 'Refund policy'),
                        ('rescheduling', 'Rescheduling policy'),
                        ('additionalCharges', 'Additional charge terms'),
                        ('terms', 'Terms & conditions'),
                      ])
                        vendorField(
                          policies,
                          f.$1,
                          f.$2,
                          lines: 3,
                          maxLength: f.$1 == 'terms' ? 10000 : 2000,
                        ),
                      SwitchListTile(
                        title: const Text('Advance required'),
                        value: vendorFlag(policies['advanceRequired']),
                        onChanged: (v) =>
                            setState(() => policies['advanceRequired'] = v),
                      ),
                      for (final f in const [
                        ('advancePercentage', 'Advance (%)'),
                        ('travelCharges', 'Travel charges'),
                        ('setupTime', 'Setup time (minutes)'),
                        ('duration', 'Service duration (minutes)'),
                      ])
                        vendorField(policies, f.$1, f.$2, number: true),
                    ],
                  ),
                if (step == 8)
                  VendorPanel(
                    title: 'Preview',
                    children: [
                      Text(
                        vendorText(d['name']),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(vendorText(d['shortDescription'])),
                      Text(vendorText(d['description'])),
                      vendorPair('Category', category?['name']),
                      vendorPair('Location', location['city']),
                      vendorPair(
                        'Offer',
                        (d['offer'] as Map?)?['type'] ?? 'Booking',
                      ),
                      const Text(
                        'Review pricing, stock, location and policies before saving. Saved drafts are published after approval.',
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (validation.isNotEmpty) Text(validation),
          VendorMutationNotice(state),
          if (state.conflict)
            OutlinedButton(
              onPressed: () {
                setState(() {
                  draft = null;
                  dirty = false;
                });
                ref.invalidate(vendorDataProvider(vendorRead(path)));
              },
              child: const Text('Reload current server version'),
            ),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              if (step > 0)
                OutlinedButton(
                  onPressed: () => setState(() => step--),
                  child: const Text('Previous'),
                ),
              if (step < steps.length - 1)
                FilledButton(
                  onPressed: () {
                    if (form.currentState!.validate()) setState(() => step++);
                  },
                  child: const Text('Next'),
                ),
              OutlinedButton(
                onPressed:
                    state.busy ||
                        state.unknown ||
                        (widget.id == null && meta['canCreate'] != true)
                    ? null
                    : () => save(path),
                child: Text(state.busy ? 'Saving…' : 'Save draft'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget attribute(Map<String, dynamic> values, Map<String, dynamic> f) {
    final key = vendorText(f['key']), label = vendorText(f['label']);
    return switch (f['type']) {
      'boolean' => SwitchListTile(
        title: Text(label),
        value: vendorFlag(values[key]),
        onChanged: (v) => setState(() => values[key] = v),
      ),
      'select' => vendorSelect(
        values,
        key,
        label,
        (f['options'] as List).map(vendorText).toList(),
      ),
      _ => vendorField(
        values,
        key,
        label,
        number: f['type'] == 'number',
        lines: f['type'] == 'textarea' ? 3 : 1,
        maxLength: f['type'] == 'textarea' ? 3000 : 300,
      ),
    };
  }

  Widget sellFields(Map<String, dynamic> sell) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 14),
      const Text(
        'Selling configuration',
        style: TextStyle(fontWeight: FontWeight.w600),
      ),
      vendorField(sell, 'price', 'Selling price', number: true, required: true),
      vendorField(
        sell,
        'stock',
        'Stock',
        number: true,
        integer: true,
        required: true,
      ),
      vendorField(
        sell,
        'sku',
        'SKU (leave blank for existing server generation)',
        maxLength: 100,
      ),
      vendorField(
        sell,
        'minimum',
        'Minimum quantity',
        number: true,
        integer: true,
      ),
      vendorField(
        sell,
        'maximum',
        'Maximum quantity',
        number: true,
        integer: true,
      ),
      vendorField(sell, 'weight', 'Weight', number: true),
      vendorField(sell, 'shippingAmount', 'Shipping amount', number: true),
      SwitchListTile(
        title: const Text('Available to buy'),
        value: vendorFlag(sell['available']),
        onChanged: (v) => setState(() => sell['available'] = v),
      ),
      SwitchListTile(
        title: const Text('Shipping required'),
        value: vendorFlag(sell['shippingRequired']),
        onChanged: (v) => setState(() => sell['shippingRequired'] = v),
      ),
      const Text(''),
    ],
  );
  Widget bookFields(Map<String, dynamic> book) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 14),
      const Text(
        'Booking configuration',
        style: TextStyle(fontWeight: FontWeight.w600),
      ),
      vendorField(book, 'price', 'Booking price', number: true, required: true),
      vendorField(book, 'capacity', 'Capacity', number: true, integer: true),
      vendorField(
        book,
        'minimum',
        'Minimum quantity',
        number: true,
        integer: true,
      ),
      vendorField(
        book,
        'maximum',
        'Maximum quantity',
        number: true,
        integer: true,
      ),
      vendorSelect(book, 'mode', 'Booking mode', ['Scheduled', 'Quantity']),
      vendorSelect(book, 'duration', 'Duration', [
        'Hourly',
        'Daily',
        'Weekly',
        'Custom',
      ]),
      vendorField(
        book,
        'durationMinutes',
        'Custom duration (minutes)',
        number: true,
        integer: true,
      ),
      vendorField(book, 'startDate', 'Available from (YYYY-MM-DD)'),
      vendorField(book, 'endDate', 'Available until (YYYY-MM-DD)'),
      vendorField(book, 'advance', 'Advance per unit', number: true),
      vendorField(
        book,
        'cancellation',
        'Cancellation policy',
        lines: 3,
        maxLength: 5000,
      ),
      vendorField(book, 'refund', 'Refund policy', lines: 3, maxLength: 5000),
      vendorField(
        book,
        'instructions',
        'Booking instructions',
        lines: 3,
        maxLength: 5000,
      ),
      for (final slot in vendorRows(book['slots']).indexed)
        Row(
          children: [
            Expanded(
              child: vendorField(slot.$2, 'start', 'Slot start (HH:mm)'),
            ),
            const SizedBox(width: 7),
            Expanded(child: vendorField(slot.$2, 'end', 'Slot end (HH:mm)')),
            IconButton(
              tooltip: 'Remove slot',
              onPressed: () =>
                  setState(() => (book['slots'] as List).removeAt(slot.$1)),
              icon: const Icon(AppIcons.close),
            ),
          ],
        ),
      OutlinedButton(
        onPressed: () => setState(
          () => (book['slots'] as List).add({'start': '09:00', 'end': '10:00'}),
        ),
        child: const Text('Add time slot'),
      ),
      SwitchListTile(
        title: const Text('Available to book'),
        value: vendorFlag(book['available']),
        onChanged: (v) => setState(() => book['available'] = v),
      ),
    ],
  );
  Future<void> save(String path) async {
    if (!form.currentState!.validate()) return;
    // Optional date/amount inputs use null, matching Zod's nullable contracts.
    final draftModel = VendorListingDraft(draft!);
    final body = draftModel.toJson();
    for (final part in ['pricing']) {
      final map = body[part] as Map;
      for (final key in ['seasonalFrom', 'seasonalTo']) {
        if (map[key] == '') map[key] = null;
      }
    }
    final book = (body['offer'] as Map?)?['book'] as Map?;
    if (book != null) {
      for (final key in ['startDate', 'endDate']) {
        if (book[key] == '') book[key] = null;
      }
    }
    final error = draftModel.validate();
    if (error != null) {
      setState(() => validation = error);
      return;
    }
    final result = await ref
        .read(vendorMutationProvider(path).notifier)
        .run(path, widget.id == null ? 'POST' : 'PUT', body);
    if (result != null && mounted) {
      setState(() => dirty = false);
      context.go('/vendor/services/${result['id'] ?? widget.id}');
    }
  }
}

class VendorPackagesScreen extends ConsumerWidget {
  const VendorPackagesScreen({super.key, required this.serviceId});
  final String serviceId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = vendorDataProvider(
      vendorRead('/services/$serviceId/packages'),
    );
    return VendorScaffold(
      title: 'Service Packages',
      child: ListView(
        padding: vendorPagePadding(context),
        children: [
          const VendorHeading(
            'Service Packages',
            description:
                'Create thoughtful packages with clear pricing and inclusions.',
          ),
          FilledButton(
            onPressed: () =>
                context.push('/vendor/services/$serviceId/packages/new'),
            child: const Text('Add package'),
          ),
          VendorAsync(
            value: ref.watch(provider),
            retry: () => ref.invalidate(provider),
            builder: (raw) => Column(
              children: [
                if (vendorRows(raw).isEmpty) vendorEmpty(),
                for (final p in vendorRows(raw))
                  VendorPanel(
                    title: vendorText(p['name']),
                    children: [
                      Text(vendorText(p['description'])),
                      vendorPair('Price', vendorMoney(p['price'])),
                      vendorPair('Final price', vendorMoney(p['finalPrice'])),
                      vendorPair('Discount (%)', p['discount']),
                      VendorBadge(
                        vendorFlag(p['active']) ? 'Active' : 'Inactive',
                      ),
                      OutlinedButton(
                        onPressed: () =>
                            context.push('/vendor/packages/${p['id']}/edit'),
                        child: const Text('Edit package'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class VendorPackageEditor extends ConsumerStatefulWidget {
  const VendorPackageEditor({super.key, this.id, this.serviceId});
  final String? id, serviceId;
  @override
  ConsumerState<VendorPackageEditor> createState() => _PackageEditorState();
}

class _PackageEditorState extends ConsumerState<VendorPackageEditor> {
  Map<String, dynamic>? fields;
  final form = GlobalKey<FormState>();
  @override
  Widget build(BuildContext context) {
    final path = '/packages${widget.id == null ? '' : '/${widget.id}'}',
        provider = vendorDataProvider(vendorRead(path)),
        state = ref.watch(vendorMutationProvider(path));
    return VendorScaffold(
      title: widget.id == null ? 'Add package' : 'Edit package',
      child: ListView(
        padding: vendorPagePadding(context),
        children: [
          if (widget.id != null && fields == null)
            VendorAsync(
              value: ref.watch(provider),
              retry: () => ref.invalidate(provider),
              builder: (raw) {
                fields = vendorObject(jsonDecode(jsonEncode(raw)));
                return editor(path, state);
              },
            )
          else
            editor(path, state),
        ],
      ),
    );
  }

  Widget editor(String path, VendorMutationState state) {
    fields ??= {
      'serviceId': widget.serviceId,
      'name': '',
      'description': '',
      'price': 0,
      'discount': 0,
      'minimumGuests': null,
      'maximumGuests': null,
      'duration': null,
      'featured': false,
      'active': false,
      'items': <Map<String, dynamic>>[],
      'optionalItems': '',
      'terms': '',
      'images': <String>[],
    };
    final f = fields!;
    return Form(
      key: form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const VendorHeading(
            'Service package',
            description: 'Package changes to an approved service require renewed approval.',
          ),
          VendorPanel(
            title: 'Package details',
            icon: AppIcons.layers,
            children: [
              vendorField(
                f,
                'name',
                'Package name',
                required: true,
                maxLength: 200,
              ),
              vendorField(
                f,
                'description',
                'Description',
                lines: 3,
                maxLength: 5000,
              ),
            ],
          ),
          VendorPanel(
            title: 'Pricing & capacity',
            icon: AppIcons.money,
            children: [
              VendorResponsiveGrid(
                children: [
                  for (final field in const [
                    ('price', 'Price'),
                    ('discount', 'Discount (%)'),
                    ('minimumGuests', 'Minimum guests'),
                    ('maximumGuests', 'Maximum guests'),
                    ('duration', 'Duration (min)'),
                  ])
                    vendorField(
                      f,
                      field.$1,
                      field.$2,
                      number: true,
                      integer: [
                        'minimumGuests',
                        'maximumGuests',
                        'duration',
                      ].contains(field.$1),
                    ),
                ],
              ),
            ],
          ),
          VendorPanel(
            title: 'Visibility',
            icon: AppIcons.eye,
            children: [
              for (final key in ['featured', 'active'])
                SwitchListTile(
                  title: Text(key == 'featured' ? 'Featured' : 'Active'),
                  value: vendorFlag(f[key]),
                  onChanged: (v) => setState(() => f[key] = v),
                ),
            ],
          ),
          for (final item in vendorRows(f['items']).indexed)
            VendorPanel(
              key: ObjectKey(item.$2),
              title: 'Package item ${item.$1 + 1}',
              children: [
                vendorField(
                  item.$2,
                  'name',
                  'Item name',
                  required: true,
                  maxLength: 200,
                ),
                vendorField(
                  item.$2,
                  'description',
                  'Description',
                  maxLength: 500,
                ),
                vendorField(item.$2, 'quantity', 'Quantity', number: true),
                vendorField(item.$2, 'unit', 'Unit', maxLength: 50),
                TextButton(
                  onPressed: () =>
                      setState(() => (f['items'] as List).removeAt(item.$1)),
                  child: const Text('Remove item'),
                ),
              ],
            ),
          OutlinedButton(
            onPressed: () => setState(
              () => (f['items'] as List).add({
                'name': '',
                'description': '',
                'quantity': 1,
                'unit': '',
              }),
            ),
            child: const Text('Add package item'),
          ),
          const SizedBox(height: 16),
          VendorPanel(
            title: 'Options & terms',
            icon: AppIcons.document,
            children: [
              vendorField(
                f,
                'optionalItems',
                'Optional items',
                lines: 3,
                maxLength: 5000,
              ),
              vendorField(f, 'terms', 'Terms', lines: 3, maxLength: 5000),
            ],
          ),
          VendorAsync(
            value: ref.watch(
              vendorDataProvider(
                vendorRead('/services/${f['serviceId']}/images'),
              ),
            ),
            retry: () => ref.invalidate(
              vendorDataProvider(
                vendorRead('/services/${f['serviceId']}/images'),
              ),
            ),
            builder: (raw) => VendorPanel(
              title: 'Package images',
              children: [
                if (vendorRows(raw).isEmpty)
                  const Text('Add images to the parent service first.'),
                for (final image in vendorRows(raw).indexed)
                  CheckboxListTile(
                    title: Text('Service image ${image.$1 + 1}'),
                    value: (f['images'] as List? ?? []).contains(
                      image.$2['id'],
                    ),
                    onChanged: (v) => setState(() {
                      final images =
                          f.putIfAbsent('images', () => <String>[]) as List;
                      if (v == true) {
                        images.add(image.$2['id']);
                      } else {
                        images.remove(image.$2['id']);
                      }
                    }),
                  ),
              ],
            ),
          ),
          VendorMutationNotice(state),
          FilledButton(
            onPressed: state.busy || state.unknown
                ? null
                : () async {
                    if (!form.currentState!.validate()) return;
                    final package = VendorPackageDraft(f);
                    final error = package.validate();
                    if (error != null) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(AppSnackBar(content: Text(error)));
                      return;
                    }
                    final body = package.toJson();
                    final result = await ref
                        .read(vendorMutationProvider(path).notifier)
                        .run(path, widget.id == null ? 'POST' : 'PUT', body);
                    if (result != null && mounted) context.pop();
                  },
            child: const Text('Save package'),
          ),
          if (widget.id != null)
            Wrap(
              spacing: 7,
              children: [
                TextButton(
                  onPressed: state.busy || state.unknown
                      ? null
                      : () async {
                          final reason = await vendorReason(
                            context,
                            'Delete unused package?',
                            required: false,
                          );
                          if (reason != null) {
                            final result = await ref
                                .read(vendorMutationProvider(path).notifier)
                                .run(path, 'DELETE', {
                                  'expectedUpdatedAt': f['updatedAt'],
                                });
                            if (result != null && mounted) context.pop();
                          }
                        },
                  child: const Text('Delete package'),
                ),
                TextButton(
                  onPressed: state.busy || state.unknown
                      ? null
                      : () async {
                          final reason = await vendorReason(
                            context,
                            'Duplicate this package?',
                            required: false,
                          );
                          if (reason != null) {
                            await ref
                                .read(vendorMutationProvider(path).notifier)
                                .run('$path/duplicate', 'POST', {
                                  'expectedUpdatedAt': f['updatedAt'],
                                });
                          }
                        },
                  child: const Text('Duplicate'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
