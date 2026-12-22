import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/workspace_widgets.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../../customer_workspace/customer_workspace_ui.dart';

class AddressesScreen extends ConsumerStatefulWidget {
  const AddressesScreen({super.key});
  @override
  ConsumerState<AddressesScreen> createState() => _AddressesScreenState();
}

class _AddressesScreenState extends ConsumerState<AddressesScreen> {
  int _page = 1;
  @override
  Widget build(BuildContext context) {
    final mutation = ref.watch(customerMutationProvider('addresses'));
    return WorkspaceScaffold(
      title: 'Addresses',
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(customerAddressesProvider(_page));
          await settleWorkspaceRefresh(
            ref.read(customerAddressesProvider(_page).future),
          );
        },
        child: ListView(
          padding: const EdgeInsets.all(21),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const WorkspaceHeading(
              'Your addresses',
              description:
                  'Keep your delivery and billing details in one place.',
            ),
            FilledButton(
              onPressed: () => context.push('/addresses/create'),
              child: const Text('Add address'),
            ),
            const SizedBox(height: 21),
            if (mutation.error != null) WorkspaceProblem(error: mutation.error),
            WorkspaceAsync(
              value: ref.watch(customerAddressesProvider(_page)),
              retry: () => ref.invalidate(customerAddressesProvider(_page)),
              builder: (data) => Column(
                children: [
                  if (data.rows.isEmpty)
                    const EmptyState(
                      title: 'No saved addresses',
                      message: 'Add an address for deliveries and billing.',
                    ),
                  for (final address in data.rows)
                    WorkspacePanel(
                      title: address.fullName.isEmpty
                          ? address.type
                          : address.fullName,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(address.label),
                          if (address.phone.isNotEmpty) Text(address.phone),
                          if (address.isDefault)
                            const WorkspaceStatus('Default'),
                          Wrap(
                            spacing: 7,
                            children: [
                              TextButton(
                                onPressed: mutation.busy || mutation.unknown
                                    ? null
                                    : () => context.push(
                                        '/addresses/${address.id}/edit',
                                      ),
                                child: const Text('Edit'),
                              ),
                              if (!address.isDefault)
                                TextButton(
                                  onPressed: mutation.busy || mutation.unknown
                                      ? null
                                      : () async {
                                          await ref
                                              .read(
                                                customerMutationProvider(
                                                  'addresses',
                                                ).notifier,
                                              )
                                              .submit(
                                                (r) => r.saveAddress(
                                                  address,
                                                  makeDefault: true,
                                                ),
                                              );
                                        },
                                  child: const Text('Set default'),
                                ),
                              TextButton(
                                onPressed: mutation.busy || mutation.unknown
                                    ? null
                                    : () async {
                                        final confirmed =
                                            await showConfirmationDialog(
                                              context,
                                              title: 'Delete address?',
                                              message:
                                                  'Remove this saved address?',
                                              confirmLabel: 'Delete',
                                            );
                                        if (!confirmed || !mounted) return;
                                        await ref
                                            .read(
                                              customerMutationProvider(
                                                'addresses',
                                              ).notifier,
                                            )
                                            .submit(
                                              (r) => r.saveAddress(
                                                address,
                                                remove: true,
                                              ),
                                            );
                                      },
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  WorkspacePagination(
                    page: _page,
                    hasMore: data.hasMore,
                    onPage: (p) => setState(() => _page = p),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
