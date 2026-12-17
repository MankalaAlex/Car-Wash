import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../helpers/api_error_helper.dart';
import '../../helpers/flutter_toast.dart';
import '../../repositories/auth/auth_repository.dart';
import '../../models/auth/login_model.dart';
import '../../routes/app_routes.dart';

class LoginController extends GetxController {
  final AuthRepository repository = AuthRepository();

  TextEditingController emailController = TextEditingController();
  RxBool isLoading = false.obs;

  Future<void> requestOtp() async {
    if (emailController.text.trim().isEmpty) {
      errorToast("enter_phone_number".tr);
      return;
    }

    isLoading(true);

    try {
      final input = emailController.text.trim();

      final resp = await repository.postRequestOtpPhone({"phone": input});

      isLoading(false);

      final data = Loginmodel.fromJson(resp.data);

      if (!data.success) {
        errorToast(data.message);
        return;
      }

      /// EVERY number goes to the OTP screen.
      ///
      /// There is no signup screen any more: the backend creates the customer
      /// record from the mobile number on the fly, so a brand new number and an
      /// existing one follow exactly the same path.
      Get.toNamed(
        Routes.otpPage,
        arguments: {
          "customerId": data.id,
          "phone": data.phone.isNotEmpty ? data.phone : input,
          "expiresInSeconds": data.expiresInSeconds,
          "resendAfterSeconds": data.resendAfterSeconds,
          "otpLength": data.otpLength,
          "isNewCustomer": data.isNewCustomer,
        },
      )?.then((result) {
        // "Change" on the OTP screen pops the number back so it is pre-filled
        // here, minus the +966 prefix the field already shows.
        if (result is String && result.trim().isNotEmpty) {
          emailController.text = localNumber(result);
        }
      });
    } catch (e) {
      isLoading(false);
      debugPrint("Request OTP Error: $e");

      errorToast(apiErrorMessage(e, "something_went_wrong".tr));
    }
  }

  /// Strips the country code so the number can go back into the field, which
  /// renders "+966" as a fixed prefix.
  static String localNumber(String value) {
    final digits = value.trim().replaceAll(RegExp(r"[^0-9]"), "");
    if (digits.startsWith("966") && digits.length > 3) {
      return digits.substring(3);
    }
    return digits;
  }
}
