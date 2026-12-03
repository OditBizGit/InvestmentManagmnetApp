/// Body of `POST /api/Announcement/SendToInvestors`.
class SendAnnouncementRequest {
  const SendAnnouncementRequest({
    required this.subject,
    required this.message,
  });

  final String subject;
  final String message;

  Map<String, dynamic> toJson() => {
    'subject': subject,
    'message': message,
  };
}

/// Delivery counts returned in `data` after an announcement is sent.
class AnnouncementSummary {
  const AnnouncementSummary({
    this.activeInvestors = 0,
    this.emailsSent = 0,
    this.emailsFailed = 0,
    this.emailsSkipped = 0,
    this.inAppNotificationsSaved = 0,
    this.pushDevicesAttempted = 0,
    this.pushDevicesSucceeded = 0,
    this.investorsWithNotificationFailure = 0,
    this.investorsWithIncompletePush = 0,
  });

  /// Response keys, in the order the summary is shown.
  static const List<String> keys = [
    'activeInvestors',
    'emailsSent',
    'emailsFailed',
    'emailsSkipped',
    'inAppNotificationsSaved',
    'pushDevicesAttempted',
    'pushDevicesSucceeded',
    'investorsWithNotificationFailure',
    'investorsWithIncompletePush',
  ];

  final int activeInvestors;
  final int emailsSent;
  final int emailsFailed;
  final int emailsSkipped;
  final int inAppNotificationsSaved;
  final int pushDevicesAttempted;
  final int pushDevicesSucceeded;
  final int investorsWithNotificationFailure;
  final int investorsWithIncompletePush;

  /// True when [json] carries at least one of the nine summary keys.
  static bool hasAnyKey(Map<String, dynamic> json) =>
      keys.any((key) => _read(json, key) != null);

  factory AnnouncementSummary.fromJson(Map<String, dynamic> json) {
    int value(String key) => _toInt(_read(json, key));
    return AnnouncementSummary(
      activeInvestors: value('activeInvestors'),
      emailsSent: value('emailsSent'),
      emailsFailed: value('emailsFailed'),
      emailsSkipped: value('emailsSkipped'),
      inAppNotificationsSaved: value('inAppNotificationsSaved'),
      pushDevicesAttempted: value('pushDevicesAttempted'),
      pushDevicesSucceeded: value('pushDevicesSucceeded'),
      investorsWithNotificationFailure: value(
        'investorsWithNotificationFailure',
      ),
      investorsWithIncompletePush: value('investorsWithIncompletePush'),
    );
  }
}

/// Response envelope `{status, message, data, code}`.
class SendAnnouncementResponse {
  const SendAnnouncementResponse({
    required this.status,
    required this.message,
    required this.code,
    this.data,
  });

  final bool status;
  final String message;
  final int code;

  /// Null when the server returned no usable summary.
  final AnnouncementSummary? data;

  factory SendAnnouncementResponse.fromJson(Map<String, dynamic> json) {
    final rawData = _read(json, 'data');
    AnnouncementSummary? summary;
    if (rawData is Map) {
      final map = Map<String, dynamic>.from(rawData);
      if (AnnouncementSummary.hasAnyKey(map)) {
        summary = AnnouncementSummary.fromJson(map);
      }
    }

    final rawMessage = _read(json, 'message');
    return SendAnnouncementResponse(
      status: _toBool(_read(json, 'status')),
      message: rawMessage is String ? rawMessage.trim() : '',
      code: _toInt(_read(json, 'code')),
      data: summary,
    );
  }
}

/// Reads [key] in camelCase, then in PascalCase.
dynamic _read(Map<String, dynamic> json, String key) {
  if (json.containsKey(key)) return json[key];
  final pascal = key[0].toUpperCase() + key.substring(1);
  return json[pascal];
}

int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.isFinite ? value.toInt() : 0;
  if (value is String) {
    final text = value.trim();
    return int.tryParse(text) ?? double.tryParse(text)?.toInt() ?? 0;
  }
  return 0;
}

bool _toBool(dynamic value) {
  if (value is bool) return value;
  if (value is String) return value.trim().toLowerCase() == 'true';
  return false;
}
