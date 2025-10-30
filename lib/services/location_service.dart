import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class LocationService {
  Future<Position?> getCurrentLocation() async {
    var serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      // Try to prompt user to enable location services
      await Geolocator.openLocationSettings();
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return await _getLastKnownSafe();
      }
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return null;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      // Direct user to app settings
      await Geolocator.openAppSettings();
      return await _getLastKnownSafe();
    }

    try {
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
      );
    } catch (_) {
      return await _getLastKnownSafe();
    }
  }

  Future<Position?> _getLastKnownSafe() async {
    try {
      return await Geolocator.getLastKnownPosition();
    } catch (_) {
      return null;
    }
  }

  // Returns pair (timeZoneId, gmtOffsetSeconds)
  Future<(String, int)> getTimeZoneByLatLng({
    required double lat,
    required double lng,
    String apiKey = 'YOUR_TIMEZONEDB_API_KEY',
  }) async {
    var url = Uri.parse(
      'https://api.timezonedb.com/v2.1/get-time-zone?key=$apiKey&format=json&by=position&lat=$lat&lng=$lng',
    );
    try {
      var res = await http.get(url);
      if (res.statusCode != 200) {
        return ('UTC', 0);
      }
      Map<String, dynamic> data = json.decode(res.body) as Map<String, dynamic>;
      var zoneName = (data['zoneName'] as String?) ?? 'UTC';
      var gmtOffset = (data['gmtOffset'] as num?)?.toInt() ?? 0; // seconds
      return (zoneName, gmtOffset);
    } catch (_) {
      return ('UTC', 0);
    }
  }

  Future<String> getTimeZoneId() async {
    // Prefer device timezone to avoid external API/key dependency
    try {
      return DateTime.now().timeZoneName;
    } catch (_) {
      var pos = await getCurrentLocation();
      if (pos == null) return 'UTC';
      var (id, _) = await getTimeZoneByLatLng(
        lat: pos.latitude,
        lng: pos.longitude,
      );
      return id;
    }
  }

  Future<int> getOffsetSecondsByZoneId(
    String zoneId, {
    String apiKey = 'YOUR_TIMEZONEDB_API_KEY',
  }) async {
    var url = Uri.parse(
      'https://api.timezonedb.com/v2.1/get-time-zone?key=$apiKey&format=json&by=zone&zone=$zoneId',
    );
    try {
      var res = await http.get(url);
      if (res.statusCode != 200) return 0;
      Map<String, dynamic> data = json.decode(res.body) as Map<String, dynamic>;
      return (data['gmtOffset'] as num?)?.toInt() ?? 0;
    } catch (_) {
      return 0;
    }
  }
}
