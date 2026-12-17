import 'package:car_wash_customer_app/app/bindings/auth/otp_binding.dart';
import 'package:car_wash_customer_app/app/localization/localization.dart';
import 'package:car_wash_customer_app/app/views/auth/otp_screen_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// Opens the OTP screen and returns the future that completes on pop.
Future<Future<dynamic>?> _openOtpScreen(
  WidgetTester tester, {
  required String phone,
  Locale locale = Localization.localeEnglishUS,
}) async {
  await tester.pumpWidget(
    GetMaterialApp(
      translations: Localization(),
      locale: locale,
      home: const SizedBox.shrink(),
      getPages: [
        GetPage(
          name: '/otp',
          page: () => const OtpScreenView(),
          binding: OtpBinding(),
        ),
      ],
    ),
  );

  final popped = Get.toNamed(
    '/otp',
    arguments: {
      'customerId': 'customer-1',
      'phone': phone,
      'expiresInSeconds': 300,
      'resendAfterSeconds': 60,
      'otpLength': 6,
    },
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));

  return popped;
}

void main() {
  tearDown(Get.reset);

  testWidgets('shows the number the OTP was sent to with a change action', (
    tester,
  ) async {
    await _openOtpScreen(tester, phone: '+966547896546');

    expect(find.text('+966 547896546'), findsOneWidget);
    expect(find.text('Change'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps the phone number LTR when the app is in Arabic', (
    tester,
  ) async {
    await _openOtpScreen(
      tester,
      phone: '+966547896546',
      locale: Localization.localeArabic,
    );

    final phoneText = tester.widget<Text>(find.text('+966 547896546'));
    expect(phoneText.textDirection, TextDirection.ltr);
    expect(tester.takeException(), isNull);
  });

  testWidgets('change pops the number back so it can be edited', (
    tester,
  ) async {
    final popped = await _openOtpScreen(tester, phone: '+966547896546');

    await tester.tap(find.text('Change'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(await popped, '+966547896546');
  });
}
