// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Kyoto Tourism App';

  @override
  String get mapTitle => 'Map';

  @override
  String get searchDestination => 'Search Destination';

  @override
  String get arGuideTitle => 'AR Tourist Guide';

  @override
  String get loading => 'Loading...';

  @override
  String get homeTitle => 'Home';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get languageSetting => 'Language';

  @override
  String get recenterMessage => 'Tracking current location.';

  @override
  String get locationNotReady => 'Current location not ready.';

  @override
  String get destinationSetTap => 'Tapped location set as destination.';

  @override
  String get destinationSetSearch => 'Destination set. Press the route button.';

  @override
  String get locationServiceDisabled =>
      'Location services are disabled. Please enable them.';

  @override
  String get locationDenied => 'Location access denied.';

  @override
  String get locationDeniedForever =>
      'Location access permanently denied. Please change settings.';

  @override
  String get loadDataFailed => 'Failed to load tourist spot data';

  @override
  String get routeDisplayed => 'Route displayed.';

  @override
  String get routeCoordsNotFound => 'Route coordinates not found.';

  @override
  String get routeInfoNotFound => 'No route information found in API response.';

  @override
  String get routeFailed => 'Route retrieval failed';

  @override
  String get routeError => 'Route retrieval error';

  @override
  String get travelModeCar => 'Car';

  @override
  String get travelModePublic => 'Public';

  @override
  String get travelModeWalk => 'Walk';

  @override
  String get searching => 'Searching';

  @override
  String get showRoute => 'Show Route';

  @override
  String get locationGetting => 'Getting Location...';

  @override
  String get currentLocation => 'Current Location';

  @override
  String get tapToListen => 'Tap to listen to AI guide';

  @override
  String get routeToHere => 'Route to here';
}
