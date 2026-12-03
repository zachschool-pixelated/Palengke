/// Application-wide constants aligned with PalengkeGo business rules.
class AppConstants {
  AppConstants._();

  static const String appName = 'PalengkeGo';
  static const String appTagline = 'Mobile Wet Market Pre-Order & Stall Finder';

  /// Flat ₱5 service fee per completed customer checkout.
  static const double serviceFeePhp = 5.0;

  /// Optional ₱100 monthly subscription for priority stall placement.
  static const double prioritySubscriptionPhp = 100.0;

  /// Philippine Standard Geographic Code (PSGC) REST API base URL.
  static const String psgcBaseUrl = 'https://psgc.gitlab.io/api';

  /// Preset morning pickup slots for pre-orders.
  static const List<String> pickupTimeSlots = [
    '6:00 AM',
    '6:30 AM',
    '7:00 AM',
    '7:30 AM',
    '8:00 AM',
    '9:00 AM',
    '10:00 AM',
  ];
}
