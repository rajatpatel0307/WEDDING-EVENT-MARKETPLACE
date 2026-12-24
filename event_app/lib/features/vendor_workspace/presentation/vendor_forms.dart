import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';

import '../../../core/utils/request_cancellation.dart';
import '../../../core/presentation/app_feedback.dart';
import '../../auth/auth_ui.dart';
import '../vendor_workspace.dart';
import 'vendor_providers.dart';
import 'vendor_widgets.dart';

class VendorVerificationScreen extends ConsumerStatefulWidget {
  const VendorVerificationScreen({super.key});
  @override
  ConsumerState<VendorVerificationScreen> createState() => _VerificationState();
}

class _VerificationState extends ConsumerState<VendorVerificationScreen> {
  Map<String, dynamic>? draft;
  String version = '', docType = 'PAN', docNumber = '';
  int step = 0;
  double? progress;
  bool selecting = false, dirty = false;
  final form = GlobalKey<FormState>();
  final upload = RequestCancellation();
  @override
  void dispose() {
    upload.cancel();
    super.dispose();
  }

  void reset() {
    setState(() {
      draft = null;
      dirty = false;
    });
    ref.invalidate(vendorVerificationProvider);
  }

  Future<void> pickDocument() async {
    if (selecting) return;
    final owner = ref.read(vendorIdentityProvider);
    setState(() => selecting = true);
    try {
      final selected = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
      );
      if (!mounted ||
          owner != ref.read(vendorIdentityProvider) ||
          selected == null) {
        return;
      }
      if ((await selected.length() ?? 6 * 1024 * 1024) > 5 * 1024 * 1024) {
        throw const FormatException('Choose a document under 5 MB.');
      }
      final bytes = await selected.readAsBytes();
      if (!mounted || owner != ref.read(vendorIdentityProvider)) return;
      if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
        throw const FormatException('Choose a PDF, PNG or JPEG under 5 MB.');
      }
      setState(() => progress = 0);
      await ref
          .read(vendorMutationProvider('/onboarding/documents').notifier)
          .run(
            '/onboarding/documents',
            'POST',
            {
              'type': docType,
              'number': docNumber,
              'base64': base64Encode(bytes),
            },
            cancel: upload,
            progress: (v) {
              if (mounted && owner == ref.read(vendorIdentityProvider)) {
                setState(() => progress = v);
              }
            },
          );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          AppSnackBar(
            content: Text(
              e is FormatException
                  ? e.message
                  : 'Unable to select this document.',
            ),
          ),
        );
      }
    } finally {
      try {
        await FilePicker.clearTemporaryFiles();
      } catch (_) {}
      if (mounted) {
        setState(() {
          selecting = false;
          progress = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(vendorIdentityProvider, (_, _) {
      if (mounted) {
        setState(() {
          draft = null;
          dirty = false;
        });
      }
    });
    final state = ref.watch(vendorMutationProvider('/onboarding')),
        docState = ref.watch(vendorMutationProvider('/onboarding/documents'));
    return VendorFormGuard(
      dirty: dirty,
      busy: state.busy,
      child: VendorScaffold(
        title: 'Verification',
        verification: true,
        restricted: true,
        actions: [
          IconButton(
            tooltip: 'Refresh verification',
            onPressed: state.busy ? null : reset,
            icon: const Icon(AppIcons.refresh),
          ),
        ],
        child: ref
            .watch(vendorVerificationProvider)
            .when(
              skipLoadingOnRefresh: false,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: TextButton(
                  onPressed: reset,
                  child: const Text('Retry verification'),
                ),
              ),
              data: (profile) {
                if (draft == null) {
                  draft = vendorObject(jsonDecode(jsonEncode(profile.fields)));
                  version = profile.updatedAt;
                }
                final d = draft!,
                    location = d.putIfAbsent(
                      'location',
                      () => <String, dynamic>{},
                    ) as Map<String, dynamic>;
                location.putIfAbsent('country', () => 'India');
                d.putIfAbsent('categories', () => <String>[]);
                final enabled =
                    profile.editable &&
                    !state.busy &&
                    !state.unknown &&
                    !selecting &&
                    !docState.busy &&
                    !docState.unknown;
                return ListView(
                  padding: vendorPagePadding(context),
                  children: [
                    const VendorHeading(
                      'Business verification',
                      description: 'Complete your business profile and submit it for administrator review.',
                    ),
                    VendorPanel(
                      title: 'Application status',
                      children: [
                        VendorBadge(profile.status),
                        if (profile.incomplete)
                          const Text(
                            'Verification incomplete — continue your saved application.',
                          ),
                        if (profile.reason.isNotEmpty)
                          vendorPair('Review reason', profile.reason),
                        if (!profile.editable)
                          const Text(
                            'This profile cannot be changed during review, approval or suspension.',
                          ),
                        if (profile.missingDocuments.isNotEmpty)
                          vendorPair(
                            'Required documents',
                            profile.missingDocuments.join(', '),
                          ),
                        for (final h in profile.history)
                          vendorPair(
                            'Cycle ${h['cycle']} · ${vendorDate(vendorText(h['createdAt']))}',
                            '${vendorText(h['status'])} ${vendorText(h['reason'])}',
                          ),
                      ],
                    ),
                    LinearProgressIndicator(value: (step + 1) / 4),
                    const SizedBox(height: 14),
                    Text('Step ${step + 1} of 4'),
                    Wrap(
                      spacing: 7,
                      children: [
                        for (final s in const [
                          (0, 'Business'),
                          (1, 'Categories'),
                          (2, 'Location'),
                          (3, 'Documents'),
                        ])
                          ChoiceChip(
                            selected: step == s.$1,
                            onSelected: state.busy
                                ? null
                                : (_) => setState(() => step = s.$1),
                            label: Text(s.$2),
                          ),
                      ],
                    ),
                    Form(
                      key: form,
                      onChanged: () {
                        if (!dirty) setState(() => dirty = true);
                      },
                      child: AbsorbPointer(
                        absorbing: !enabled,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (step == 0)
                              VendorPanel(
                                title: 'Business information',
                                children: [
                                  vendorField(
                                    d,
                                    'businessName',
                                    'Business name',
                                    required: true,
                                    maxLength: 200,
                                  ),
                                  vendorField(
                                    d,
                                    'businessDescription',
                                    'Business description',
                                    required: true,
                                    lines: 4,
                                    maxLength: 5000,
                                  ),
                                  vendorField(
                                    d,
                                    'businessEmail',
                                    'Business email',
                                    required: true,
                                    maxLength: 320,
                                  ),
                                  vendorField(
                                    d,
                                    'businessPhone',
                                    'Business phone',
                                    required: true,
                                    maxLength: 20,
                                  ),
                                  vendorField(
                                    d,
                                    'gst',
                                    'GST number',
                                    maxLength: 50,
                                  ),
                                  vendorField(
                                    d,
                                    'pan',
                                    'PAN number',
                                    maxLength: 20,
                                  ),
                                ],
                              ),
                            if (step == 1)
                              VendorPanel(
                                title: 'Business categories',
                                children: [
                                  for (final category in profile.categories)
                                    CheckboxListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(category),
                                      value: (d['categories'] as List).contains(
                                        category,
                                      ),
                                      onChanged: !enabled
                                          ? null
                                          : (v) => setState(() {
                                              final selected =
                                                  d['categories'] as List;
                                              if (v == true) {
                                                selected.add(category);
                                              } else {
                                                selected.remove(category);
                                              }
                                              dirty = true;
                                            }),
                                    ),
                                ],
                              ),
                            if (step == 2)
                              VendorPanel(
                                title: 'Business location',
                                children: [
                                  vendorField(
                                    location,
                                    'address',
                                    'Address',
                                    required: true,
                                    maxLength: 300,
                                  ),
                                  vendorField(
                                    location,
                                    'city',
                                    'City',
                                    required: true,
                                    maxLength: 100,
                                  ),
                                  vendorField(
                                    location,
                                    'state',
                                    'State',
                                    required: true,
                                    maxLength: 100,
                                  ),
                                  vendorField(
                                    location,
                                    'country',
                                    'Country',
                                    required: true,
                                    maxLength: 100,
                                  ),
                                  vendorField(
                                    location,
                                    'postalCode',
                                    'Postal code',
                                    maxLength: 20,
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (step == 3)
                      VendorPanel(
                        title: 'Verification documents',
                        children: [
                          const Text(
                            'PDF, PNG or JPEG · up to 5 MB each · maximum six documents. Documents are private and are not downloaded automatically.',
                          ),
                          for (final doc in profile.documents)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    doc.type,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  VendorBadge(doc.status),
                                  if (doc.reason.isNotEmpty) Text(doc.reason),
                                  if (enabled)
                                    TextButton(
                                      onPressed: () async {
                                        final reason = await vendorReason(
                                          context,
                                          'Remove ${doc.type}?',
                                          required: false,
                                        );
                                        if (reason != null) {
                                          await ref
                                              .read(
                                                vendorMutationProvider(
                                                  '/onboarding/documents',
                                                ).notifier,
                                              )
                                              .run(
                                                '/onboarding/documents/${doc.id}',
                                                'DELETE',
                                                {},
                                              );
                                        }
                                      },
                                      child: const Text('Remove / replace'),
                                    ),
                                ],
                              ),
                            ),
                          if (enabled && profile.documents.length < 6) ...[
                            DropdownButtonFormField<String>(
                              initialValue: docType,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Document type',
                              ),
                              items: [
                                for (final type in [
                                  'PAN',
                                  'Identity Proof',
                                  'Address Proof',
                                  'Business Registration',
                                  'GST',
                                  'Other Supporting Document',
                                ])
                                  DropdownMenuItem(
                                    value: type,
                                    child: Text(type),
                                  ),
                              ],
                              onChanged: (v) => setState(() => docType = v!),
                            ),
                            TextField(
                              decoration: const InputDecoration(
                                labelText: 'Document number (optional)',
                              ),
                              maxLength: 100,
                              onChanged: (v) => docNumber = v.trim(),
                            ),
                            OutlinedButton.icon(
                              onPressed: selecting ? null : pickDocument,
                              icon: const Icon(AppIcons.attach),
                              label: const Text('Select & upload document'),
                            ),
                          ],
                          if (progress != null)
                            LinearProgressIndicator(value: progress),
                          VendorMutationNotice(docState),
                        ],
                      ),
                    VendorMutationNotice(state),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        if (step > 0)
                          OutlinedButton(
                            onPressed: () => setState(() => step--),
                            child: const Text('Previous'),
                          ),
                        if (step < 3)
                          FilledButton(
                            onPressed: () {
                              if (form.currentState!.validate()) {
                                setState(() => step++);
                              }
                            },
                            child: const Text('Next'),
                          ),
                        if (profile.editable)
                          OutlinedButton(
                            onPressed: !enabled
                                ? null
                                : () => persist(d, false),
                            child: const Text('Save progress'),
                          ),
                        if (step == 3 && profile.editable)
                          FilledButton(
                            onPressed: !enabled ? null : () => persist(d, true),
                            child: const Text('Submit for verification'),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
      ),
    );
  }

  Future<void> persist(Map<String, dynamic> d, bool submit) async {
    if (!form.currentState!.validate()) return;
    if (submit) {
      final confirmation = await vendorReason(
        context,
        'Submit for administrator verification?',
        required: false,
      );
      if (confirmation == null) return;
    }
    final body = <String, Object?>{
      for (final key in [
        'businessName',
        'businessDescription',
        'businessEmail',
        'businessPhone',
        'gst',
        'pan',
        'categories',
        'location',
      ])
        key:
            d[key] ??
            (key == 'location'
                ? <String, dynamic>{}
                : key == 'categories'
                ? <String>[]
                : ''),
      'expectedUpdatedAt': version,
    };
    final result = await ref
        .read(vendorMutationProvider('/onboarding').notifier)
        .run(
          submit ? '/onboarding/submit' : '/onboarding',
          submit ? 'POST' : 'PUT',
          body,
        );
    if (result != null && mounted) {
      reset();
      await ref.read(authSessionProvider.notifier).refreshSession();
    }
  }
}

class VendorProfileScreen extends ConsumerStatefulWidget {
  const VendorProfileScreen({super.key, this.business = false});
  final bool business;
  @override
  ConsumerState<VendorProfileScreen> createState() => _ProfileState();
}

class _ProfileState extends ConsumerState<VendorProfileScreen> {
  Map<String, dynamic>? fields;
  final form = GlobalKey<FormState>();
  bool dirty = false;
  String get path => widget.business ? '/business' : '/profile';
  @override
  Widget build(BuildContext context) {
    ref.listen(vendorIdentityProvider, (_, _) {
      fields = null;
      dirty = false;
    });
    final provider = vendorDataProvider(vendorRead(path)),
        state = ref.watch(vendorMutationProvider(path));
    return VendorScaffold(
      title: widget.business ? 'Business Profile' : 'Account Profile',
      restricted: !widget.business,
      actions: [
        IconButton(
          tooltip: 'Refresh profile',
          onPressed: state.busy
              ? null
              : () {
                  setState(() => fields = null);
                  ref.invalidate(provider);
                },
          icon: const Icon(AppIcons.refresh),
        ),
      ],
      child: ListView(
        padding: vendorPagePadding(context),
        children: [
          VendorHeading(
            widget.business ? 'Business Profile' : 'Account Profile',
          ),
          VendorAsync(
            value: ref.watch(provider),
            retry: () => ref.invalidate(provider),
            builder: (raw) {
              final data = vendorObject(raw);
              if (fields == null) {
                final record = widget.business
                    ? vendorObject(data['vendor'])
                    : data;
                fields = widget.business
                    ? {
                        'name': record['businessName'],
                        'description': record['description'],
                        'email': record['businessEmail'],
                        'phone': record['businessPhone'],
                        'gst': record['gst'] ?? '',
                        'pan': record['pan'] ?? '',
                        'categoryIds': vendorRows(data['categories'])
                            .map((c) => c['id'])
                            .toList(),
                        'expectedUpdatedAt': record['updatedAt'],
                      }
                    : {
                        'firstName': record['firstName'],
                        'lastName': record['lastName'] ?? '',
                        'phone': record['phone'] ?? '',
                        'expectedUpdatedAt': record['updatedAt'],
                      };
              }
              final f = fields!;
              return Form(
                key: form,
                onChanged: () {
                  if (!dirty) setState(() => dirty = true);
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AbsorbPointer(
                      absorbing: state.busy || state.unknown,
                      child: VendorPanel(
                        title: widget.business
                            ? 'Business details'
                            : 'Your details',
                        children: [
                          if (widget.business) ...[
                            vendorField(
                              f,
                              'name',
                              'Business name',
                              required: true,
                              maxLength: 200,
                            ),
                            vendorField(
                              f,
                              'description',
                              'Business description',
                              required: true,
                              lines: 4,
                              maxLength: 10000,
                            ),
                            vendorField(
                              f,
                              'email',
                              'Business email',
                              required: true,
                              maxLength: 320,
                            ),
                            vendorField(
                              f,
                              'phone',
                              'Business phone',
                              required: true,
                              maxLength: 20,
                            ),
                            vendorField(f, 'gst', 'GST number', maxLength: 50),
                            vendorField(f, 'pan', 'PAN number', maxLength: 20),
                            const Text('Business categories'),
                            for (final c in vendorRows(
                              data['availableCategories'],
                            ))
                              CheckboxListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(vendorText(c['name'])),
                                subtitle: vendorFlag(c['active'])
                                    ? null
                                    : const Text('Inactive category'),
                                value: (f['categoryIds'] as List).contains(
                                  c['id'],
                                ),
                                onChanged: (v) => setState(() {
                                  final selected = f['categoryIds'] as List;
                                  if (v == true) {
                                    selected.add(c['id']);
                                  } else {
                                    selected.remove(c['id']);
                                  }
                                  dirty = true;
                                }),
                              ),
                          ] else ...[
                            vendorPair('Email', data['email']),
                            vendorField(
                              f,
                              'firstName',
                              'First name',
                              required: true,
                              maxLength: 100,
                            ),
                            vendorField(
                              f,
                              'lastName',
                              'Last name',
                              maxLength: 100,
                            ),
                            vendorField(f, 'phone', 'Phone', maxLength: 20),
                          ],
                        ],
                      ),
                    ),
                    VendorMutationNotice(state),
                    FilledButton(
                      onPressed: state.busy || state.unknown
                          ? null
                          : () async {
                              if (!form.currentState!.validate()) return;
                              final result = await ref
                                  .read(vendorMutationProvider(path).notifier)
                                  .run(path, 'PUT', f);
                              if (result != null && mounted) {
                                setState(() {
                                  fields = null;
                                  dirty = false;
                                });
                                await ref
                                    .read(authSessionProvider.notifier)
                                    .refreshSession();
                              }
                            },
                      child: const Text('Save changes'),
                    ),
                    if (widget.business) ...[
                      OutlinedButton(
                        onPressed: () => context.push('/vendor/media'),
                        child: const Text('Manage logo, cover & portfolio'),
                      ),
                      OutlinedButton(
                        onPressed: () => context.push('/vendor/locations'),
                        child: const Text('Business locations'),
                      ),
                      for (final l in vendorRows(data['locations']))
                        VendorPanel(
                          title: vendorText(l['city']),
                          children: [
                            Text(
                              '${vendorText(l['address'])}\n${vendorText(l['state'])} · ${vendorText(l['postalCode'])}',
                            ),
                            if (vendorFlag(l['isPrimary']))
                              const VendorBadge('Primary'),
                          ],
                        ),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Promotions and business locations follow the existing WorkspaceForms schema.
class VendorResourceEditor extends ConsumerStatefulWidget {
  const VendorResourceEditor({super.key, required this.kind, this.id});
  final String kind;
  final String? id;
  @override
  ConsumerState<VendorResourceEditor> createState() => _ResourceEditorState();
}

class _ResourceEditorState extends ConsumerState<VendorResourceEditor> {
  Map<String, dynamic>? fields;
  final form = GlobalKey<FormState>();
  @override
  Widget build(BuildContext context) {
    final path = '/${widget.kind}${widget.id == null ? '' : '/${widget.id}'}',
        provider = vendorDataProvider(vendorRead(path)),
        state = ref.watch(vendorMutationProvider(path));
    return VendorScaffold(
      title: widget.kind == 'locations'
          ? 'Business location'
          : '${widget.id == null ? 'Add' : 'Edit'} ${widget.kind == 'offers' ? 'offer' : 'coupon'}',
      child: ListView(
        padding: vendorPagePadding(context),
        children: [
          VendorHeading(
            widget.kind == 'locations'
                ? 'Business location'
                : '${widget.id == null ? 'Create' : 'Edit'} ${widget.kind == 'offers' ? 'offer' : 'coupon'}',
            description: widget.kind == 'locations'
                ? 'Keep your business addresses and contact details current.'
                : 'Set the details, eligibility and dates for your promotion.',
          ),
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
    final location = widget.kind == 'locations';
    fields ??= location
        ? {
            'name': '',
            'type': 'Business Location',
            'address': '',
            'line2': '',
            'city': '',
            'district': '',
            'state': '',
            'country': 'India',
            'postalCode': '',
            'contactNumber': '',
            'latitude': null,
            'longitude': null,
            'primary': false,
            'active': true,
          }
        : {
            'name': '',
            'description': '',
            'serviceId': null,
            'discountType': 'Percentage',
            'discountValue': 0,
            'minimumAmount': null,
            'maximumDiscount': null,
            'usageLimit': null,
            'startDate': '',
            'endDate': '',
            'active': true,
          };
    final f = fields!;
    return Form(
      key: form,
      child: VendorPanel(
        title: location ? 'Location details' : 'Promotion details',
        icon: location ? AppIcons.location : AppIcons.gift,
        children: [
          vendorField(
            f,
            'name',
            location
                ? 'Location name'
                : widget.kind == 'coupons'
                ? 'Coupon code'
                : 'Offer name',
            required: !location,
            maxLength: 200,
          ),
          if (location) ...[
            vendorSelect(f, 'type', 'Location type', [
              'Main Office',
              'Branch Office',
              'Store',
              'Warehouse',
              'Studio',
              'Workshop',
              'Business Location',
            ]),
            for (final entry in const [
              ('address', 'Address'),
              ('line2', 'Address line 2'),
              ('city', 'City'),
              ('district', 'District'),
              ('state', 'State'),
              ('country', 'Country'),
              ('postalCode', 'Postal code'),
              ('contactNumber', 'Contact number'),
            ])
              vendorField(
                f,
                entry.$1,
                entry.$2,
                required: [
                  'address',
                  'city',
                  'state',
                  'country',
                ].contains(entry.$1),
              ),
            SwitchListTile(
              title: const Text('Primary location'),
              value: vendorFlag(f['primary'] ?? f['isPrimary']),
              onChanged: (v) => setState(() => f['primary'] = v),
            ),
            vendorCoordinate(f, 'latitude', 'Latitude', 90),
            vendorCoordinate(f, 'longitude', 'Longitude', 180),
          ] else ...[
            vendorField(f, 'description', 'Description', lines: 3),
            vendorSelect(f, 'discountType', 'Discount type', [
              'Percentage',
              'Fixed',
            ]),
            vendorField(
              f,
              'discountValue',
              'Discount value',
              number: true,
              required: true,
            ),
            vendorField(f, 'minimumAmount', 'Minimum amount', number: true),
            vendorField(f, 'maximumDiscount', 'Maximum discount', number: true),
            vendorField(
              f,
              'usageLimit',
              'Usage limit',
              number: true,
              integer: true,
            ),
            vendorField(
              f,
              'startDate',
              'Start date (YYYY-MM-DD)',
              required: true,
            ),
            vendorField(f, 'endDate', 'End date (YYYY-MM-DD)', required: true),
          ],
          SwitchListTile(
            title: const Text('Active'),
            value: vendorFlag(f['active']),
            onChanged: (v) => setState(() => f['active'] = v),
          ),
          VendorMutationNotice(state),
          FilledButton(
            onPressed: state.busy || state.unknown
                ? null
                : () async {
                    if (!form.currentState!.validate()) return;
                    final keys = location
                        ? [
                            'name',
                            'type',
                            'address',
                            'line2',
                            'city',
                            'district',
                            'state',
                            'country',
                            'postalCode',
                            'contactNumber',
                            'latitude',
                            'longitude',
                            'primary',
                            'active',
                          ]
                        : [
                            'name',
                            'description',
                            'serviceId',
                            'discountType',
                            'discountValue',
                            'minimumAmount',
                            'maximumDiscount',
                            'usageLimit',
                            'startDate',
                            'endDate',
                            'active',
                          ];
                    final body = <String, Object?>{
                      for (final key in keys)
                        if (f.containsKey(key)) key: f[key],
                      if (location && widget.id != null)
                        'expectedUpdatedAt': f['updatedAt'],
                    };
                    if (location) {
                      body['primary'] ??= vendorFlag(f['isPrimary']);
                    }
                    final result = await ref
                        .read(vendorMutationProvider(path).notifier)
                        .run(path, widget.id == null ? 'POST' : 'PUT', body);
                    if (result != null && mounted) context.pop();
                  },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class VendorLocationsScreen extends ConsumerWidget {
  const VendorLocationsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = vendorDataProvider(vendorRead('/locations'));
    return VendorScaffold(
      title: 'Locations',
      child: ListView(
        padding: vendorPagePadding(context),
        children: [
          const VendorHeading(
            'Business locations',
            description: 'The places where your business comes together.',
          ),
          FilledButton(
            onPressed: () => context.push('/vendor/locations/new'),
            child: const Text('Add location'),
          ),
          VendorAsync(
            value: ref.watch(provider),
            retry: () => ref.invalidate(provider),
            builder: (raw) => Column(
              children: [
                for (final l in vendorRows(raw))
                  VendorPanel(
                    title: vendorText(l['name'] ?? l['city']),
                    children: [
                      Text(
                        '${vendorText(l['address'])}\n${vendorText(l['city'])}, ${vendorText(l['state'])}',
                      ),
                      if (vendorFlag(l['primary'] ?? l['isPrimary']))
                        const VendorBadge('Primary'),
                      OutlinedButton(
                        onPressed: () =>
                            context.push('/vendor/locations/${l['id']}/edit'),
                        child: const Text('Edit location'),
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
