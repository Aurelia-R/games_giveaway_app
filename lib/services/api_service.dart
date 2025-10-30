import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/game_model.dart';

class ApiService {
  static const String _gamerPowerUrl = 'https://gamerpower.com/api/giveaways';
  static const String _exchangeUrl =
      'https://v6.exchangerate-api.com/v6/c98e89a63cd221a5ed16da8b/latest/USD';

  Future<List<GameModel>> fetchGiveaways() async {
    var res = await http.get(Uri.parse(_gamerPowerUrl));
    if (res.statusCode != 200) {
      return [];
    }
    var data = json.decode(res.body) as List<dynamic>;
    var games = <GameModel>[];
    for (var e in data) {
      games.add(GameModel.fromJson(e as Map<String, dynamic>));
    }
    return games;
  }

  Future<Map<String, double>> fetchExchangeRates() async {
    var res = await http.get(Uri.parse(_exchangeUrl));
    if (res.statusCode != 200) {
      return {};
    }
    var data = json.decode(res.body) as Map<String, dynamic>;
    var conversionRates = data['conversion_rates'] as Map<String, dynamic>;
    var rates = <String, double>{};
    for (var entry in conversionRates.entries) {
      rates[entry.key] = (entry.value as num).toDouble();
    }
    return rates;
  }
}
