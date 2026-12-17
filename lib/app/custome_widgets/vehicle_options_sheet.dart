import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../custome_widgets/custome_confirmation_dialog.dart';
import '../routes/app_routes.dart';

/// "Make Model" label for a vehicle map returned by `customer-vehicles`.
String vehicleDisplayName(Map<String, dynamic> vehicle) {
  return [vehicle["make"], vehicle["model"]]
      .map((e) => (e ?? '').toString().trim())
      .where((e) => e.isNotEmpty)
      .join(' ');
}

/// Bottom sheet with Edit / Delete for a saved vehicle.
///
/// Shared by the My Vehicles screen and by the "Confirm Car Wash" booking
/// screen, so the 3-dot menu behaves identically in both places.
void showVehicleOptionsSheet({
  required Map<String, dynamic> vehicle,
  required Future<void> Function() onChanged,
  required Future<void> Function() onDelete,
}) {
  final title = vehicleDisplayName(vehicle);
  final plate =
      (vehicle["vehicle_number"] ?? vehicle["vehicleNumber"] ?? "").toString();
  final displayTitle = title.isEmpty ? plate : title;

  Get.bottomSheet(
    SafeArea(
      top: true,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              displayTitle,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            if (plate.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                plate,
                style: const TextStyle(fontSize: 15, color: Colors.black54),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 20),

            // ---- Edit Button ----
            ListTile(
              leading: const Icon(Icons.edit, color: Colors.black87),
              title: Text(
                "edit".tr,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () async {
                Get.back(); // Close bottom sheet
                final result = await Get.toNamed(
                  Routes.addcar,
                  arguments: {'isEditing': true, 'vehicle': vehicle},
                );
                if (result == true) {
                  await onChanged();
                }
              },
            ),

            const Divider(),

            // ---- Delete Button ----
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: Text(
                "delete".tr,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.red,
                ),
              ),
              onTap: () {
                Get.back(); // Close bottom sheet
                Get.dialog(
                  CustomConfirmationDialog(
                    header: "delete_vehicle".tr,
                    body:
                        "${"are_you_sure_you_want_to_delete".tr} $displayTitle?",
                    yesText: "delete".tr,
                    noText: "cancel".tr,
                    onYes: () async {
                      Get.back(); // Close confirmation dialog
                      await onDelete();
                    },
                    onNo: () => Get.back(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    ),
    isScrollControlled: true,
  );
}
