import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../services/session_service.dart';

Future<void> logout({bool forceLogout = true}) async {
  // You can add confirmation dialog here if needed
  // if (SharedPrefsHelper.readBoolean("checkIn") && !forceLogout) {
  //   Get.dialog(
  //     CustomConfirmationDialog(
  //       header: "cons_confirmation".tr,
  //       body: 'cons_aut_clcok_out'.tr,
  //       onYes: () async {
  //         deleteDataAndRedirectLoginPage();
  //       },
  //       noText: 'cons_cancel'.tr,
  //       yesText: "cons_continue".tr,
  //     ),
  //     barrierColor: Constants.bgBackDropColor,
  //     barrierDismissible:
  //         false, // Prevents closing the dialog by tapping outside
  //   );
  // }

  await deleteDataAndRedirectLoginPage();
}

Future<void> deleteDataAndRedirectLoginPage() async {
  // Clears the token AND the cached profile so the session can never be half
  // logged in after a manual logout.
  await SessionService.clearSession();

  // Navigate to login page after data deletion
  Get.offAllNamed(Routes.login);
}
