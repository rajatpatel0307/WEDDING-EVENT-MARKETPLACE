import '../../../../core/utils/money_value.dart';
import '../../../bookings/bookings.dart';
import '../../../addresses/addresses.dart';

class CustomerEvent {
  const CustomerEvent({
    required this.id,
    required this.name,
    required this.type,
    required this.date,
    required this.city,
    required this.state,
    required this.guests,
    required this.status,
    this.endDate,
    this.startTime,
    this.endTime,
    this.brideName = '',
    this.groomName = '',
    this.description = '',
    this.updatedAt,
    this.budget,
    this.committed,
    this.bookedServices = 0,
  });
  final String id,
      name,
      type,
      date,
      city,
      state,
      status,
      brideName,
      groomName,
      description;
  final String? endDate, startTime, endTime, updatedAt;
  final int guests, bookedServices;
  final MoneyValue? budget, committed;
  bool get editable => !['Cancelled', 'Completed'].contains(status);
}

class EventDetails {
  const EventDetails({
    required this.event,
    required this.bookings,
    required this.guests,
    required this.guestTotal,
    required this.confirmedGuests,
    this.committed,
    this.captured,
  });
  final CustomerEvent event;
  final List<BookingSummary> bookings;
  final List<EventGuest> guests;
  final int guestTotal, confirmedGuests;
  final MoneyValue? committed, captured;
}

class EventGuest {
  const EventGuest({
    required this.id,
    required this.name,
    required this.status,
    this.email = '',
    this.phone = '',
    this.group = '',
    this.invitation = 'NotSent',
    this.attendees = 1,
    this.dietary = '',
    this.notes = '',
  });
  final String id,
      name,
      status,
      email,
      phone,
      group,
      invitation,
      dietary,
      notes;
  final int attendees;
}

class EventInput {
  const EventInput({
    required this.name,
    required this.type,
    required this.date,
    required this.city,
    required this.state,
    required this.guests,
    required this.budget,
    this.endDate = '',
    this.startTime = '',
    this.endTime = '',
    this.brideName = '',
    this.groomName = '',
    this.description = '',
    this.expectedUpdatedAt,
  });
  final String name,
      type,
      date,
      city,
      state,
      budget,
      endDate,
      startTime,
      endTime,
      brideName,
      groomName,
      description;
  final int guests;
  final String? expectedUpdatedAt;
  Map<String, Object?> toJson() => {
    'name': name.trim(),
    'type': type,
    'eventDate': date,
    'city': city.trim(),
    'state': state.trim(),
    'guests': guests,
    'budget': budget,
    'endDate': endDate,
    'startTime': startTime,
    'endTime': endTime,
    'brideName': brideName.trim(),
    'groomName': groomName.trim(),
    'description': description.trim(),
    if (expectedUpdatedAt != null) 'expectedUpdatedAt': expectedUpdatedAt,
  };
  String? validate(String today) {
    if (name.trim().length < 2 || name.length > 200) {
      return 'Enter an event name with 2–200 characters.';
    }
    if (!eventTypes.contains(type)) return 'Select a supported event type.';
    if (DateTime.tryParse(date) == null || date.compareTo(today) < 0) {
      return 'Choose today or a future event date.';
    }
    if (endDate.isNotEmpty &&
        (DateTime.tryParse(endDate) == null || endDate.compareTo(date) < 0)) {
      return 'End date must be on or after the start date.';
    }
    if ((startTime.isEmpty != endTime.isEmpty) ||
        (startTime.isNotEmpty && endTime.compareTo(startTime) <= 0)) {
      return 'Provide valid start and end times on the same day.';
    }
    if (city.trim().length < 2 || city.length > 100 || state.length > 100) {
      return 'Enter a valid city and state.';
    }
    if (guests < 1 || guests > 100000) {
      return 'Guest count must be between 1 and 100000.';
    }
    final amount = MoneyValue.parse(budget);
    if (amount == null || amount.minor < 0 || amount.minor > 10000000000) {
      return 'Enter a budget between 0 and 100000000.';
    }
    return null;
  }
}

// workspace.service.js eventInput; no dynamic event-type endpoint exists.
const eventTypes = [
  'Wedding',
  'Engagement',
  'Reception',
  'Sangeet',
  'Mehndi',
  'Birthday',
  'Anniversary',
  'Corporate',
  'Other',
];

class EventLocation {
  const EventLocation({
    required this.address,
    this.type = 'Other',
    this.name = '',
    this.venue = '',
    this.contactName = '',
    this.contactPhone = '',
    this.instructions = '',
  });
  final CustomerAddress address;
  final String type, name, venue, contactName, contactPhone, instructions;
  Map<String, Object?> toJson() => {
    ...address.locationJson(),
    'type': type,
    'name': name,
    'venue': venue,
    'contactName': contactName,
    'contactPhone': contactPhone,
    'instructions': instructions,
  };
}
