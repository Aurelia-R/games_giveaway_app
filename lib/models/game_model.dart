class GameModel {
  final int id;
  final String title;
  final String? worth; // Original price string like "$59.99" or "N/A"
  final String? thumbnail;
  final String? platform;
  final String? openGiveawayUrl;
  final String? publishedDate; // ISO8601 string from API
  final String? endDate; // ISO8601 string or null
  final String? description;

  GameModel({
    required this.id,
    required this.title,
    this.worth,
    this.thumbnail,
    this.platform,
    this.openGiveawayUrl,
    this.publishedDate,
    this.endDate,
    this.description,
  });

  factory GameModel.fromJson(Map<String, dynamic> json) {
    return GameModel(
      id: json['id'] is String ? int.tryParse(json['id']) ?? 0 : (json['id'] ?? 0) as int,
      title: (json['title'] ?? '') as String,
      worth: json['worth'] as String?,
      thumbnail: json['thumbnail'] as String?,
      platform: json['platforms'] as String? ?? json['platform'] as String?,
      openGiveawayUrl: json['open_giveaway_url'] as String?,
      publishedDate: json['published_date'] as String?,
      endDate: json['end_date'] as String?,
      description: json['description'] as String? ?? json['short_description'] as String?,
    );
  }
}


