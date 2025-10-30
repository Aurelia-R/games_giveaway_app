class UserSettings {
  final String currencyCode;
  final String timeZoneId;

  const UserSettings({
    this.currencyCode = 'USD',
    this.timeZoneId = 'UTC',
  });

  UserSettings copyWith({String? currencyCode, String? timeZoneId}) {
    return UserSettings(
      currencyCode: currencyCode ?? this.currencyCode,
      timeZoneId: timeZoneId ?? this.timeZoneId,
    );
  }
}


