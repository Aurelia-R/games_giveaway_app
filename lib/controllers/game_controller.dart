import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;

import '../models/game_model.dart';
import '../models/user_settings_model.dart';
import '../services/api_service.dart';
import '../services/db_service.dart';
import '../services/wishlist_service.dart';
import '../services/location_service.dart';

class GameController extends ChangeNotifier {
  final ApiService _apiService;
  final DatabaseService _dbService;
  final LocationService _locationService;
  final WishlistService _wishlistService;

  GameController({
    ApiService? apiService,
    DatabaseService? dbService,
    LocationService? locationService,
    WishlistService? wishlistService,
  })  : _apiService = apiService ?? ApiService(),
        _dbService = dbService ?? DatabaseService(),
        _locationService = locationService ?? LocationService(),
        _wishlistService = wishlistService ?? WishlistService();

  List<GameModel> _allGames = [];
  List<GameModel> _visibleGames = [];
  Map<String, double> _rates = {};
  Set<int> _wishlistIds = {};
  String? _currentUserId;
  UserSettings _settings = const UserSettings();

  var _loading = false;
  var _query = '';
  var _platformFilter = 'All';

  List<GameModel> get games => _visibleGames;
  bool get isLoading => _loading;
  String get currencyCode => _settings.currencyCode;
  String get timeZoneId => _settings.timeZoneId;
  Set<int> get wishlistIds => _wishlistIds;
  List<GameModel> get wishlistGames {
    List<GameModel> list = [];
    for (var g in _allGames) {
      if (_wishlistIds.contains(g.id)) {
        list.add(g);
      }
    }
    return list;
  }

  String get platformFilter => _platformFilter;
  List<String> get availablePlatforms {
    Set<String> set = {};
    for (var game in _allGames) {
      var platformsString = game.platform;
      if (platformsString == null) continue;
      var parts = platformsString.split(',');
      for (var part in parts) {
        var token = part.trim();
        if (token.isNotEmpty) set.add(token);
      }
    }
    List<String> list = ['All'];
    list.addAll(set.toList()..sort());
    return list;
  }

  Future<void> initialize() async {
    _loading = true;
    notifyListeners();

    await _loadSettings();
    await _loadWishlistForUser();

    var results = await Future.wait([
      _apiService.fetchGiveaways(),
      _apiService.fetchExchangeRates(),
    ]);
    _allGames = (results[0] as List<GameModel>);
    _rates = (results[1] as Map<String, double>);

    _loading = false;
    _applyAndNotify();
  }

  Future<void> setCurrentUserId(String? userId) async {
    _currentUserId = userId;
    await _loadWishlistForUser();
    notifyListeners();
  }

  void _applySearch() {
    List<GameModel> list = _allGames;
    if (_query.isNotEmpty) {
      var queryLower = _query.toLowerCase();
      list = list
          .where((game) => game.title.toLowerCase().contains(queryLower))
          .toList();
    }
    if (_platformFilter != 'All') {
      list = list
          .where(
            (game) => (game.platform ?? '').toLowerCase().contains(
              _platformFilter.toLowerCase(),
            ),
          )
          .toList();
    }
   
    _visibleGames = list;
  }

  void setSearchQuery(String query) {
    _query = query;
    _applyAndNotify();
  }

  void setPlatformFilter(String platform) {
    _platformFilter = platform;
    _applyAndNotify();
  }

  Future<void> refreshTimeZoneFromLocation() async {
    var id = await _locationService.getTimeZoneId();
    _settings = _settings.copyWith(timeZoneId: id);
    await _dbService.saveSettings(
      currencyCode: _settings.currencyCode,
      timeZoneId: id,
    );
    notifyListeners();
  }

  Future<void> updateCurrency(String code) async {
    _settings = _settings.copyWith(currencyCode: code);
    await _dbService.saveSettings(
      currencyCode: code,
      timeZoneId: _settings.timeZoneId,
    );
    notifyListeners();
  }

  Future<void> updateTimeZone(String zoneId) async {
    _settings = _settings.copyWith(timeZoneId: zoneId);
    await _dbService.saveSettings(
      currencyCode: _settings.currencyCode,
      timeZoneId: zoneId,
    );
    notifyListeners();
  }

  Future<void> toggleWishlist(int gameId) async {
    if (_currentUserId == null) return; // need login
    if (_wishlistIds.contains(gameId)) {
      await _wishlistService.removeFromWishlist(_currentUserId!, gameId);
      _wishlistIds.remove(gameId);
    } else {
      await _wishlistService.addToWishlist(_currentUserId!, gameId);
      _wishlistIds.add(gameId);
    }
    notifyListeners();
  }

  String formatPrice(String? worthString) {
    var baseUsd = _parseUsdFromWorth(worthString);
    if (baseUsd == null || baseUsd == 0) return 'FREE';
    return _formatCurrencyFromUsd(baseUsd);
  }

  String formatOriginalPrice(String? worthString) {
    var baseUsd = _parseUsdFromWorth(worthString);
    if (baseUsd == null || baseUsd == 0) return '';
    return _formatCurrencyFromUsd(baseUsd);
  }

  String formatTime(String? isoString) {
    return formatTimeInZone(isoString, _settings.timeZoneId);
  }

  String formatTimeLocal(String? isoString) {
    if (isoString == null || isoString.isEmpty) return '-';
    DateTime utc;
    try {
      utc = DateTime.parse(isoString).toUtc();
    } catch (_) {
      return isoString;
    }
    var local = utc.add(DateTime.now().timeZoneOffset);
    var df = DateFormat('yyyy-MM-dd HH:mm');
    var label = _deviceTimeZoneLabel();
    return '${df.format(local)} ($label)';
  }

  String formatTimeInZone(String? isoString, String zoneId) {
    if (isoString == null || isoString.isEmpty) return '-';
    DateTime utc;
    try {
      utc = DateTime.parse(isoString).toUtc();
    } catch (_) {
      return isoString;
    }
    try {
      var loc = tz.getLocation(zoneId);
      var zdt = tz.TZDateTime.from(utc, loc);
      var df = DateFormat('yyyy-MM-dd HH:mm');
      return '${df.format(DateTime(zdt.year, zdt.month, zdt.day, zdt.hour, zdt.minute))} ($zoneId)';
    } catch (_) {
      // Fallback: show UTC with zone label when zoneId is not valid IANA
      var df = DateFormat('yyyy-MM-dd HH:mm');
      return '${df.format(utc)} ($zoneId)';
    }
  }

  String _deviceTimeZoneLabel() {
    // Native label like WIB/UTC+07 etc. We keep as is for display only
    return DateTime.now().timeZoneName;
  }

  double? _parseUsdFromWorth(String? worthString) {
    if (worthString == null || worthString.trim().isEmpty) return null;
    var normalized = worthString.trim();
    if (normalized == 'N/A' ||
        normalized == '\u0014' ||
        normalized.toUpperCase().contains('FREE')) {
      return null;
    }
    var numberString = normalized.replaceAll(RegExp(r'[^0-9.]+'), '');
    if (numberString.isEmpty) return null;
    var parsed = double.tryParse(numberString);
    return parsed;
  }

  String _formatCurrencyFromUsd(double baseUsd) {
    var target = currencyCode.toUpperCase();
    var rate = _rates[target] ?? (target == 'USD' ? 1.0 : 0.0);
    if (rate == 0.0) return '$target ${baseUsd.toStringAsFixed(2)}';
    var converted = baseUsd * rate;

    var symbol = _currencySymbol(target);
    var formatter = NumberFormat.currency(
      symbol: symbol,
      decimalDigits: _decimalDigits(target),
    );
    return formatter.format(converted);
  }

  int _decimalDigits(String code) {
    switch (code) {
      case 'IDR':
      case 'JPY':
      case 'KRW':
        return 0;
      default:
        return 2;
    }
  }

  String _currencySymbol(String code) {
    switch (code) {
      case 'USD':
        return 'USD';
      case 'USD_FIX':
        return String.fromCharCode(36);
      case 'EUR':
        return '€';
      case 'IDR':
        return 'Rp';
      case 'JPY':
        return '¥';
      case 'GBP':
        return '£';
      default:
        return code;
    }
  }



  // Helpers
  Future<void> _loadSettings() async {
    var stored = await _dbService.getSettings();
    _settings = UserSettings(
      currencyCode: stored[DatabaseService.columnCurrencyCode] ?? 'USD',
      timeZoneId: stored[DatabaseService.columnTimeZoneId] ?? 'UTC',
    );
  }

  Future<void> _loadWishlistForUser() async {
    if (_currentUserId != null) {
      _wishlistIds = (await _wishlistService.getWishlistIds(
        _currentUserId!,
      )).toSet();
    } else {
      _wishlistIds.clear();
    }
  }

  void _applyAndNotify() {
    _applySearch();
    notifyListeners();
  }
}
