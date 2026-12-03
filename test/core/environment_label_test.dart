import 'package:flutter_test/flutter_test.dart';
import 'package:maribel_wellness_centre_application/core/network/service_locator.dart';

void main() {
  group('environmentLabelFor', () {
    test('live URL maps to Maribel Live', () {
      expect(environmentLabelFor(kLiveBaseUrl), 'Maribel Live');
    });

    test('dummy URL maps to Maribel Dummy', () {
      expect(environmentLabelFor(kDummyBaseUrl), 'Maribel Dummy');
    });

    test('unknown URL maps to null (T4)', () {
      expect(environmentLabelFor('http://example.com:1234/'), isNull);
      expect(environmentLabelFor(''), isNull);
    });

    test('trailing slash and letter case are ignored (T4)', () {
      expect(
        environmentLabelFor('http://103.38.50.206:3061'),
        environmentLabelFor(kDummyBaseUrl),
      );
      expect(
        environmentLabelFor('HTTP://MARIBELL.MICTCO.COM:3052'),
        environmentLabelFor(kLiveBaseUrl),
      );
      expect(environmentLabelFor('http://maribell.mictco.com:3052'), 'Maribel Live');
    });
  });

  group('active base URL', () {
    test('kBaseUrl is one of the two known constants (T10)', () {
      expect(kBaseUrl == kLiveBaseUrl || kBaseUrl == kDummyBaseUrl, isTrue);
      expect(environmentLabelFor(kBaseUrl), isNotNull);
    });

    test('kBaseUrl keeps its value and the label derives from it (T7)', () {
      expect(kBaseUrl, 'http://103.38.50.206:3061/');
      expect(kBaseUrl, kDummyBaseUrl);
      expect(kEnvironmentLabel, environmentLabelFor(kBaseUrl));
    });
  });
}
