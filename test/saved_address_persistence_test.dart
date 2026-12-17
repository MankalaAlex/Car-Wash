import 'dart:convert';

import 'package:car_wash_customer_app/app/controllers/booking_flow/book_slot_controller.dart';
import 'package:car_wash_customer_app/app/helpers/shared_preferences.dart';
import 'package:car_wash_customer_app/app/services/session_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _address(String id) => {
      'id': id,
      'label': 'Home',
      'address': 'King Fahd Rd',
      'latitude': 21.5,
      'longitude': 39.2,
      'houseNo': '12',
      'phoneNumber': '+966500000000',
      'pincode': '21577',
    };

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
    Get.testMode = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, (call) async => null);
  });

  test('saved addresses survive a logout and come back on the next login',
      () async {
    await _seedPrefs({
      'customerUuid': 'customer-1',
      'savedLocations_customer-1': jsonEncode([_address('addr-1')]),
    });

    final before = BookSlotController();
    await before.loadSavedLocations();

    expect(before.savedLocations.length, 1);
    expect(before.savedLocations.first.id, 'addr-1');

    // Logout: everything session related goes, the address cache stays.
    await SessionService.clearSession();
    expect(await SharedPrefsHelper.getString('customerUuid'), isEmpty);

    // Login again as the same customer and open "My Locations".
    await SharedPrefsHelper.setString('customerUuid', 'customer-1');

    final after = BookSlotController();
    await after.loadSavedLocations();

    expect(after.savedLocations.length, 1);
    expect(after.savedLocations.first.id, 'addr-1');
  });

  test('addresses are cached per customer, so accounts do not mix', () async {
    await _seedPrefs({
      'customerUuid': 'customer-2',
      'savedLocations_customer-1': jsonEncode([_address('addr-1')]),
      'savedLocations_customer-2': jsonEncode([_address('addr-2')]),
    });

    final controller = BookSlotController();
    await controller.loadSavedLocations();

    expect(controller.savedLocations.map((l) => l.id), ['addr-2']);
  });
}
