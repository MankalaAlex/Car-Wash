import 'dart:convert';

import 'package:car_wash_customer_app/app/helpers/shared_preferences.dart';
import 'package:car_wash_customer_app/app/services/session_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _jwt(Map<String, dynamic> payload) {
  String encode(Map<String, dynamic> value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');

  return '${encode({'alg': 'HS256', 'typ': 'JWT'})}.${encode(payload)}.signature';
}

Future<void> _seedPrefs(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  SharedPrefsHelper.resetCache();
  await SharedPrefsHelper.init();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const secureStorageChannel =
      MethodChannel('plugins.it_nomads.com/flutter_secure_storage');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, (call) async => null);
  });

  group('SessionService.isExpired', () {
    final now = DateTime(2026, 12, 8, 12);

    test('a token expiring in the future is still valid', () {
      final token = _jwt({
        'id': 'customer-1',
        'exp': now.add(const Duration(days: 3)).millisecondsSinceEpoch ~/ 1000,
      });

      expect(SessionService.isExpired(token, now: now), isFalse);
    });

    test('the 30 day token is reported as expired once exp passed', () {
      final token = _jwt({
        'id': 'customer-1',
        'exp': now.subtract(const Duration(minutes: 1)).millisecondsSinceEpoch ~/
            1000,
      });

      expect(SessionService.isExpired(token, now: now), isTrue);
    });

    test('a missing token counts as expired', () {
      expect(SessionService.isExpired(null, now: now), isTrue);
      expect(SessionService.isExpired('', now: now), isTrue);
    });

    test('an unreadable token is left to the server to judge', () {
      expect(SessionService.isExpired('not-a-jwt', now: now), isFalse);
      expect(SessionService.isExpired(_jwt({'id': 'customer-1'}), now: now),
          isFalse);
    });
  });

  group('SessionService.clearSession', () {
    test('drops the logged in account but keeps device data', () async {
      await _seedPrefs({
        'accessToken': 'stale-token',
        'customerUuid': 'customer-1',
        'customerName': 'Ameerpet',
        'customerEmail': 'a@b.c',
        'customerPhone': '+966547896541',
        'language_code': 'en',
        'savedLocations_customer-1': '[{"id":"addr-1"}]',
      });

      await SessionService.clearSession();

      expect(await SharedPrefsHelper.getString('customerUuid'), isEmpty);
      expect(await SharedPrefsHelper.getString('customerName'), isEmpty);
      expect(await SharedPrefsHelper.getString('customerEmail'), isEmpty);
      expect(await SharedPrefsHelper.getString('customerPhone'), isEmpty);

      // The address list and the chosen language must survive a logout.
      expect(await SharedPrefsHelper.getString('savedLocations_customer-1'),
          '[{"id":"addr-1"}]');
      expect(await SharedPrefsHelper.getString('language_code'), 'en');
    });

    test('account deletion also removes that customer\'s saved addresses',
        () async {
      await _seedPrefs({
        'customerUuid': 'customer-2',
        'language_code': 'ar',
        'savedLocations_customer-2': '[{"id":"addr-2"}]',
      });

      await SessionService.clearSessionAndDeviceData();

      expect(await SharedPrefsHelper.getString('customerUuid'), isEmpty);
      expect(
          await SharedPrefsHelper.getString('savedLocations_customer-2'), isEmpty);
      expect(await SharedPrefsHelper.getString('language_code'), 'ar');
    });
  });
}
