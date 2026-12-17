import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:car_wash_customer_app/app/helpers/flutter_toast.dart';
import 'package:car_wash_customer_app/app/helpers/shared_preferences.dart';
import 'package:car_wash_customer_app/app/repositories/auth/book_service/book_slot_repository.dart';
import 'package:car_wash_customer_app/app/services/api_service.dart';

class CarListController extends GetxController {
  final BookSlotRepository _repository = BookSlotRepository();

  String customerId = ""; // ← ADD THIS
  RxList customerVehicles = [].obs;

  RxBool isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    loadCustomerId(); // ← LOAD FIRST
  }

  // Load customerId from SharedPrefs
  Future<void> loadCustomerId() async {
    customerId = await SharedPrefsHelper.getString("customerUuid");

    if (customerId.isEmpty) {
      debugPrint("❌ No customerId found");
      return;
    }

    fetchVehicles(); // ← Fetch after ID is ready
  }

  List<dynamic> _normalizeVehicleList(dynamic data) {
    if (data is List) return data;
    if (data is Map) {
      final list = data['data'];
      if (list is List) return list;
      if (data['vehicles'] is List) return data['vehicles'];
      if (data['customerVehicles'] is List) return data['customerVehicles'];
    }
    return [];
  }

  Future<void> fetchVehicles() async {
    try {
      isLoading.value = true;

      final response = await ApiService.get(
        "customer-vehicles/me",
        requireAuthToken: true,
      );

      if (response.statusCode == 200) {
        customerVehicles.value = _normalizeVehicleList(response.data);
      }
    } catch (e) {
      debugPrint("Vehicle fetch failed: $e");
      customerVehicles.clear();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> deleteVehicle(Map<String, dynamic> vehicle) async {
    final id = vehicle["id"];
    if (id == null) return;

    try {
      final response = await _repository.deleteVehicle(id);

      if (response.data is Map && response.data["success"] == true) {
        customerVehicles.removeWhere(
          (v) => v is Map && v["id"]?.toString() == id.toString(),
        );
        successToast("vehicle_deleted_successfully".tr);
      } else {
        errorToast("unable_to_delete_vehicle".tr);
      }
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map && data["error"] is String) {
        errorToast(data["error"] as String);
      } else {
        errorToast("unable_to_delete_vehicle".tr);
      }
    } catch (e) {
      debugPrint("Vehicle delete failed: $e");
      errorToast("unable_to_delete_vehicle".tr);
    }
  }
}
