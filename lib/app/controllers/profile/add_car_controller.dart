import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:car_wash_customer_app/app/helpers/flutter_toast.dart';
import 'package:car_wash_customer_app/app/custome_widgets/wheel_loader.dart';
import 'package:car_wash_customer_app/app/repositories/auth/book_service/book_slot_repository.dart';
import 'package:car_wash_customer_app/app/helpers/shared_preferences.dart';
import 'package:car_wash_customer_app/app/services/api_service.dart';
import 'package:car_wash_customer_app/app/services/session_service.dart';

class AddCarController extends GetxController {
  final BookSlotRepository repository = BookSlotRepository();

  final vehicleNumberController = TextEditingController();
  final makeController = TextEditingController();

  String customerId = "";
  var isLoading = false.obs;

  /// Set when the screen is opened from the 3-dot menu's Edit action.
  Map<String, dynamic>? editingVehicle;

  bool get isEditing => editingVehicle != null;

  /// How long the wheel loader is kept visible at least, so a very fast save
  /// does not make the screen flash.
  static const Duration _minimumLoaderTime = Duration(seconds: 1);

  @override
  void onInit() {
    super.onInit();

    final args = Get.arguments;
    if (args is Map && args["isEditing"] == true && args["vehicle"] is Map) {
      editingVehicle = Map<String, dynamic>.from(args["vehicle"] as Map);
      vehicleNumberController.text =
          (editingVehicle!["vehicle_number"] ??
                  editingVehicle!["vehicleNumber"] ??
                  "")
              .toString();
      makeController.text = (editingVehicle!["make"] ?? "").toString();
    }

    loadCustomerId();
  }

  Future<void> loadCustomerId() async {
    customerId = await SharedPrefsHelper.getString("customerUuid");
    debugPrint("LOADED customerUuid = $customerId");

    if (customerId.isEmpty) {
      errorToast("customer_uuid_not_found".tr);
    }
  }

  Future<void> submitVehicle() async {
    // Guards against a double tap while the loader is showing.
    if (isLoading.value) return;

    if (customerId.isEmpty) {
      errorToast("customer_uuid_not_found".tr);
      return;
    }

    if (vehicleNumberController.text.trim().isEmpty ||
        makeController.text.trim().isEmpty) {
      errorToast("please_fill_all_fields".tr);
      return;
    }

    isLoading.value = true;
    showWheelLoaderDialog(size: 120);

    // Started now and awaited at the end: guarantees the wheel loader is shown
    // for at least one second even when the vehicle is saved instantly.
    final minimumLoaderTime = Future<void>.delayed(_minimumLoaderTime);

    var saved = false;
    var needsReLogin = false;

    try {
      // Duplicate Check.
      // NOTE: `GET customer-vehicles?customer_id=...` is an EMPLOYEE-only route
      // (verifyEmployeeToken), so it always answers 401 for a customer token.
      // `/me` is the customer-authenticated equivalent (token id is used).
      try {
        final existing = await ApiService.get(
          "customer-vehicles/me",
          requireAuthToken: true,
        );

        final vehicles = _vehicleList(existing.data);
        final editingId = editingVehicle?["id"]?.toString();

        final alreadyExists = vehicles.any(
          (v) =>
              (editingId == null || v["id"]?.toString() != editingId) &&
              v["vehicle_number"].toString().toLowerCase().trim() ==
                  vehicleNumberController.text.toLowerCase().trim(),
        );

        if (alreadyExists) {
          errorToast("this_vehicle_number_already_exists".tr);
          return;
        }
      } catch (e) {
        debugPrint("❌ Duplicate check error: $e");
      }

      final body = {
        "customer_id": customerId,
        "vehicle_number": vehicleNumberController.text.trim(),
        "make": makeController.text.trim(),
      };

      debugPrint("📤 ADD VEHICLE BODY → $body");

      final response = isEditing
          ? await repository.updateVehicle(editingVehicle!["id"], body)
          : await repository.postAddVehicle(body);
      debugPrint("📥 RESPONSE → ${response.data}");

      if (response.data["success"] == true) {
        saved = true;
      } else {
        errorToast(
          response.data["error"] ??
              (isEditing
                  ? "unable_to_update_vehicle".tr
                  : "unable_to_add_vehicle".tr),
        );
      }
    } on DioException catch (e) {
      debugPrint("Add vehicle error: $e");
      errorToast(_errorMessage(e));

      // The backend could not find the account behind this token: the session
      // belongs to another environment/database (or the account was deleted).
      // Keeping the user here only produces the same 401 forever.
      if (e.response?.statusCode == 401) needsReLogin = true;
    } catch (e) {
      debugPrint("Add vehicle error: $e");
      errorToast("something_went_wrong".tr);
    } finally {
      // Never dismiss the loader before the minimum time has elapsed.
      await minimumLoaderTime;

      hideWheelLoaderDialog();
      isLoading.value = false;
    }

    // Ran after the loader is dismissed: this deletes the controller.
    if (needsReLogin) {
      await _forceReLogin();
      return;
    }

    // Failed / duplicate - keep the customer on this screen.
    if (!saved) return;

    successToast(
      isEditing
          ? "vehicle_updated_successfully".tr
          : "vehicle_added_successfully".tr,
    );
    Get.back(result: true);
  }

  /// The vehicles endpoint returns a plain JSON array, but tolerate the
  /// wrapped shapes the API has used in the past.
  List<Map<String, dynamic>> _vehicleList(dynamic data) {
    if (data is List) {
      return data.whereType<Map>().map(Map<String, dynamic>.from).toList();
    }
    if (data is Map) {
      for (final key in ['data', 'vehicles', 'customerVehicles']) {
        final value = data[key];
        if (value is List) {
          return value.whereType<Map>().map(Map<String, dynamic>.from).toList();
        }
      }
    }
    return const [];
  }

  /// Prefer the backend message (e.g. "Account not found") over a generic one.
  String _errorMessage(DioException e) {
    final data = e.response?.data;
    if (data is Map && data["error"] is String) {
      return data["error"] as String;
    }
    if (e.response?.statusCode == 401) {
      return "session_expired_login".tr;
    }
    return "something_went_wrong".tr;
  }

  /// Drops the token/account of the other environment and sends the user to
  /// the login screen so a valid session is created for THIS backend.
  Future<void> _forceReLogin() async {
    // Same handling as any other dead session: auth only, device data stays.
    await SessionService.handleExpiredSession();
  }
}
