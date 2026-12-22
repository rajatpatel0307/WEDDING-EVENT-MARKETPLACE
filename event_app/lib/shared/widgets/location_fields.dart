import 'package:material_ui/material_ui.dart';

import '../../features/addresses/addresses.dart';
import 'workspace_widgets.dart';

/// The same location fields are used by the website's address and event forms.
class LocationFormController {
  LocationFormController([CustomerAddress? address])
    : fields = {
        for (final e in <String, String>{
          'Full name': address?.fullName ?? '',
          'Mobile number': address?.phone ?? '',
          'Address line 1': address?.line1 ?? '',
          'Address line 2': address?.line2 ?? '',
          'Landmark': address?.landmark ?? '',
          'City': address?.city ?? '',
          'State': address?.state ?? '',
          'District': address?.district ?? '',
          'Postal code': address?.postalCode ?? '',
          'Country': address?.country ?? 'India',
          'Latitude': address?.latitude?.toString() ?? '',
          'Longitude': address?.longitude?.toString() ?? '',
        }.entries)
          e.key: TextEditingController(text: e.value),
      };
  final Map<String, TextEditingController> fields;
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
  }

  CustomerAddress value({
    String id = '',
    String type = 'Home',
    bool isDefault = false,
  }) => CustomerAddress(
    id: id,
    type: type,
    isDefault: isDefault,
    fullName: fields['Full name']!.text,
    phone: fields['Mobile number']!.text,
    line1: fields['Address line 1']!.text,
    line2: fields['Address line 2']!.text,
    landmark: fields['Landmark']!.text,
    city: fields['City']!.text,
    state: fields['State']!.text,
    district: fields['District']!.text,
    postalCode: fields['Postal code']!.text,
    country: fields['Country']!.text,
    latitude: fields['Latitude']!.text.trim().isEmpty
        ? null
        : double.parse(fields['Latitude']!.text),
    longitude: fields['Longitude']!.text.trim().isEmpty
        ? null
        : double.parse(fields['Longitude']!.text),
  );
}

class LocationFields extends StatelessWidget {
  const LocationFields({
    super.key,
    required this.controller,
    this.onChanged,
    this.includeContact = true,
    this.error,
  });
  final LocationFormController controller;
  final VoidCallback? onChanged;
  final bool includeContact;
  final Object? error;
  static const paths = {
    'Full name': 'fullName',
    'Mobile number': 'phone',
    'Address line 1': 'line1',
    'Address line 2': 'line2',
    'Landmark': 'landmark',
    'City': 'city',
    'State': 'state',
    'District': 'district',
    'Postal code': 'postalCode',
    'Country': 'country',
    'Latitude': 'latitude',
    'Longitude': 'longitude',
  };
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final entry in controller.fields.entries)
        if (includeContact ||
            !['Full name', 'Mobile number'].contains(entry.key))
          WorkspaceField(
            label: entry.key,
            controller: entry.value,
            errorText: workspaceFieldErrors(error)[paths[entry.key]],
            required: [
              'Address line 1',
              'City',
              'State',
              'Postal code',
              'Country',
            ].contains(entry.key),
            maxLength: entry.key.startsWith('Address')
                ? 300
                : entry.key == 'Landmark' || entry.key == 'Full name'
                ? 200
                : entry.key == 'Mobile number'
                ? 25
                : entry.key == 'Postal code'
                ? 20
                : 100,
            keyboardType: entry.key == 'Mobile number'
                ? TextInputType.phone
                : entry.key == 'Latitude' || entry.key == 'Longitude'
                ? const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  )
                : null,
            onChanged: (_) => onChanged?.call(),
          ),
    ],
  );
}
