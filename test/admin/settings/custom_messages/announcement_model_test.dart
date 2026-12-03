import 'package:flutter_test/flutter_test.dart';
import 'package:maribel_wellness_centre_application/admin/settings/screens/custom_messages/model/announcement_model.dart';

import 'custom_messages_test_helpers.dart';

void main() {
  test('T1: request toJson has exactly subject and message', () {
    final json = const SendAnnouncementRequest(
      subject: 'Hello',
      message: 'World',
    ).toJson();
    expect(json, {'subject': 'Hello', 'message': 'World'});
    expect(json.keys.toSet(), {'subject', 'message'});
  });

  test('T2: summary maps all nine fields', () {
    final s = AnnouncementSummary.fromJson(summaryJson());
    expect(s.activeInvestors, 10);
    expect(s.emailsSent, 8);
    expect(s.emailsFailed, 1);
    expect(s.emailsSkipped, 1);
    expect(s.inAppNotificationsSaved, 9);
    expect(s.pushDevicesAttempted, 7);
    expect(s.pushDevicesSucceeded, 6);
    expect(s.investorsWithNotificationFailure, 2);
    expect(s.investorsWithIncompletePush, 3);
  });

  test('T3: missing and null fields parse to 0', () {
    final empty = AnnouncementSummary.fromJson(<String, dynamic>{});
    expect(empty.activeInvestors, 0);
    expect(empty.investorsWithIncompletePush, 0);

    final nulls = AnnouncementSummary.fromJson({
      'activeInvestors': null,
      'emailsSent': null,
      'emailsFailed': 'abc',
    });
    expect(nulls.activeInvestors, 0);
    expect(nulls.emailsSent, 0);
    expect(nulls.emailsFailed, 0);
  });

  test('T4: strings and doubles parse to int', () {
    final s = AnnouncementSummary.fromJson({
      'activeInvestors': '12',
      'emailsSent': 7.0,
      'emailsFailed': '3.0',
      'emailsSkipped': 4.9,
    });
    expect(s.activeInvestors, 12);
    expect(s.emailsSent, 7);
    expect(s.emailsFailed, 3);
    expect(s.emailsSkipped, 4);
  });

  test('T37: PascalCase summary and envelope keys', () {
    final response = SendAnnouncementResponse.fromJson({
      'Status': true,
      'Message': 'Done',
      'Code': 200,
      'Data': {
        'ActiveInvestors': 5,
        'EmailsSent': 4,
        'EmailsFailed': 1,
        'EmailsSkipped': 0,
        'InAppNotificationsSaved': 5,
        'PushDevicesAttempted': 3,
        'PushDevicesSucceeded': 2,
        'InvestorsWithNotificationFailure': 1,
        'InvestorsWithIncompletePush': 2,
      },
    });
    expect(response.status, isTrue);
    expect(response.message, 'Done');
    expect(response.code, 200);
    expect(response.data, isNotNull);
    expect(response.data!.activeInvestors, 5);
    expect(response.data!.emailsSent, 4);
    expect(response.data!.investorsWithIncompletePush, 2);
  });

  test('T35: response data null / not a Map / without any summary key is null',
      () {
    for (final raw in <Object?>[null, 'oops', 5, <String, dynamic>{}, <int>[]]) {
      final response = SendAnnouncementResponse.fromJson({
        'status': true,
        'message': 'ok',
        'code': 200,
        'data': raw,
      });
      expect(response.data, isNull, reason: 'data=$raw');
    }
    expect(
      SendAnnouncementResponse.fromJson({'status': true, 'message': 'ok'}).data,
      isNull,
    );
  });

  test('envelope defaults for missing status/message/code', () {
    final response = SendAnnouncementResponse.fromJson(<String, dynamic>{});
    expect(response.status, isFalse);
    expect(response.message, '');
    expect(response.code, 0);
  });
}
