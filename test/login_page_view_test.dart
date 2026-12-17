import 'package:car_wash_customer_app/app/controllers/auth/login_controller.dart';
import 'package:car_wash_customer_app/app/localization/localization.dart';
import 'package:car_wash_customer_app/app/views/auth/login_page_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  tearDown(Get.reset);

  testWidgets('places the country code on the left in Arabic', (tester) async {
    Get.put(LoginController());

    await tester.pumpWidget(
      GetMaterialApp(
        translations: Localization(),
        locale: Localization.localeArabic,
        home: const LoginView(),
      ),
    );

    final textField = tester.widget<TextField>(find.byType(TextField));
    expect(textField.decoration?.prefixIcon, isNull);
    expect(textField.decoration?.suffixIcon, isA<Directionality>());
    expect(find.text('+966'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps the country code on the left in English', (tester) async {
    Get.put(LoginController());

    await tester.pumpWidget(
      GetMaterialApp(
        translations: Localization(),
        locale: Localization.localeEnglishUS,
        home: const LoginView(),
      ),
    );

    final textField = tester.widget<TextField>(find.byType(TextField));
    expect(textField.decoration?.prefixIcon, isA<Directionality>());
    expect(textField.decoration?.suffixIcon, isNull);
    expect(find.text('+966'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
