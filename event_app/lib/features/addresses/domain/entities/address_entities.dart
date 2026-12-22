class CustomerAddress {
  const CustomerAddress({
    this.id = '',
    this.type = 'Home',
    this.fullName = '',
    this.phone = '',
    required this.line1,
    this.line2 = '',
    this.landmark = '',
    required this.city,
    required this.state,
    this.district = '',
    this.country = 'India',
    required this.postalCode,
    this.latitude,
    this.longitude,
    this.isDefault = false,
  });
  final String id,
      type,
      fullName,
      phone,
      line1,
      line2,
      landmark,
      city,
      state,
      district,
      country,
      postalCode;
  final double? latitude, longitude;
  final bool isDefault;
  String get label => [
    line1,
    line2,
    landmark,
    city,
    district,
    state,
    postalCode,
    country,
  ].where((s) => s.isNotEmpty).join(', ');
  Map<String, Object?> locationJson() => {
    'line1': line1.trim(),
    'line2': line2.trim(),
    'landmark': landmark.trim(),
    'city': city.trim(),
    'state': state.trim(),
    'district': district.trim(),
    'country': country.trim(),
    'postalCode': postalCode.trim(),
    'latitude': latitude,
    'longitude': longitude,
  };
  Map<String, Object?> toJson() => {
    ...locationJson(),
    'type': type,
    'fullName': fullName.trim(),
    'phone': phone.trim(),
    'isDefault': isDefault,
  };
  String? validate() {
    if (line1.trim().length < 3 || line1.length > 300) {
      return 'Address line 1 must contain 3–300 characters.';
    }
    if (city.trim().length < 2 ||
        state.trim().length < 2 ||
        country.trim().length < 2) {
      return 'Enter city, state and country.';
    }
    if (country.toLowerCase() == 'india'
        ? !RegExp(r'^[1-9]\d{5}$').hasMatch(postalCode.trim())
        : !RegExp(r'^[A-Za-z0-9][A-Za-z0-9 -]{1,18}[A-Za-z0-9]$')
              .hasMatch(postalCode.trim())) {
      return 'Enter a valid postal code.';
    }
    if ((latitude == null) != (longitude == null) ||
        (latitude != null && (!latitude!.isFinite || latitude!.abs() > 90)) ||
        (longitude != null &&
            (!longitude!.isFinite || longitude!.abs() > 180))) {
      return 'Enter both valid coordinates, or leave both blank.';
    }
    if (phone.isNotEmpty && !RegExp(r'^[+\d][\d ()-]{6,24}$').hasMatch(phone)) {
      return 'Enter a valid contact phone.';
    }
    return null;
  }
}
