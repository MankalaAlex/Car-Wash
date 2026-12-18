import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:car_wash_customer_app/app/models/booking%20slot/services_model.dart';
import 'package:car_wash_customer_app/app/repositories/auth/book_service/book_slot_repository.dart';

class FeaturesListController extends GetxController {
  final BookSlotRepository repository = BookSlotRepository();

  var services = <Servicesmodel>[].obs;
  var isLoading = false.obs;

  @override
  void onInit() {
    getAllServices();
    super.onInit();
  }

  /// Applies a fresher services payload fetched by another screen (e.g. the
  /// booking screen), so the cached list here never stays stale.
  void applyServices(List<Servicesmodel> fresh) {
    if (fresh.isEmpty) return;
    services.assignAll(fresh.where((service) => service.isActive));
  }

  Future<void> getAllServices() async {
    try {
      isLoading.value = true;

      final response = await repository.fetchAllServices();

      List data = response.data;
      services.value = data
          .map((e) => Servicesmodel.fromJson(e))
          .where((service) => service.isActive)
          .toList();
    } catch (e) {
      debugPrint("Error loading services: $e");
    } finally {
      isLoading.value = false;
    }
  }
}
