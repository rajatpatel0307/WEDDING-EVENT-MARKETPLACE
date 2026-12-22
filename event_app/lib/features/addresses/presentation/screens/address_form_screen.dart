import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/workspace_widgets.dart';
import '../../../../shared/widgets/location_fields.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../../customer_workspace/customer_workspace.dart';
import '../../../customer_workspace/customer_workspace_ui.dart';

class AddressFormScreen extends ConsumerStatefulWidget {
  const AddressFormScreen({super.key, this.id});
  final String? id;
  @override
  ConsumerState<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends ConsumerState<AddressFormScreen> {
  final _form = GlobalKey<FormState>();
  LocationFormController? _fields;
  String _type = 'Home';
  bool _default = false, _dirty = false;
  String? _error;
  String get _operation => 'address:${widget.id ?? 'create'}';
  @override
  void dispose() {
    _fields?.dispose();
    super.dispose();
  }

  void _load(CustomerAddress? value) {
    if (_fields != null) return;
    _fields = LocationFormController(value);
    _type = value?.type ?? 'Home';
    _default = value?.isDefault ?? false;
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    CustomerAddress address;
    try {
      address = _fields!.value(
        id: widget.id ?? '',
        type: _type,
        isDefault: _default,
      );
      final error = address.validate();
      if (error != null) {
        setState(() => _error = error);
        return;
      }
    } catch (_) {
      setState(
        () =>
            _error = 'Enter valid latitude and longitude, or leave both blank.',
      );
      return;
    }
    setState(() => _error = null);
    final result = await ref
        .read(customerMutationProvider(_operation).notifier)
        .submit((repo) => repo.saveAddress(address, create: widget.id == null));
    if (!mounted || result == null) return;
    setState(() => _dirty = false);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    if (context.canPop()) {
      context.pop(true);
    } else {
      context.go('/addresses');
    }
  }

  @override
  Widget build(BuildContext context) {
    final mutation = ref.watch(customerMutationProvider(_operation));
    Widget form(CustomerAddress? address) {
      _load(address);
      return UnsavedWorkspaceForm(
        dirty: _dirty,
        busy: mutation.busy,
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(21),
            children: [
              WorkspaceHeading(
                widget.id == null ? 'Add address' : 'Edit address',
              ),
              if (_error != null) WorkspaceProblem(message: _error),
              if (mutation.error != null)
                WorkspaceProblem(error: mutation.error),
              AbsorbPointer(
                absorbing: mutation.busy || mutation.unknown,
                child: Column(
                  children: [
                    WorkspaceSelect(
                      label: 'Address type',
                      value: _type,
                      items: const [
                        ('Home', 'Home'),
                        ('Work', 'Work'),
                        ('Billing', 'Billing'),
                        ('Other', 'Other'),
                      ],
                      onChanged: (v) => setState(() {
                        _type = v;
                        _dirty = true;
                      }),
                    ),
                    LocationFields(
                      controller: _fields!,
                      error: mutation.error,
                      onChanged: () => setState(() => _dirty = true),
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Set as default address'),
                      value: _default,
                      onChanged: (v) => setState(() {
                        _default = v ?? false;
                        _dirty = true;
                      }),
                    ),
                  ],
                ),
              ),
              PrimaryButton(
                label: 'Save address',
                loading: mutation.busy,
                onPressed: mutation.unknown ? null : _submit,
              ),
              if (mutation.unknown)
                TextButton(
                  onPressed: () => context.push('/addresses'),
                  child: const Text('Check saved addresses'),
                ),
            ],
          ),
        ),
      );
    }

    return WorkspaceScaffold(
      title: widget.id == null ? 'Add Address' : 'Edit Address',
      child: widget.id == null
          ? form(null)
          : WorkspaceAsync(
              value: ref.watch(customerAddressProvider(widget.id!)),
              retry: () => ref.invalidate(customerAddressProvider(widget.id!)),
              builder: form,
            ),
    );
  }
}
