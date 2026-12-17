import 'package:dio/dio.dart';
import 'package:car_wash_customer_app/app/models/booking%20slot/saved_location_model.dart';
import 'package:car_wash_customer_app/app/services/api_service.dart';
import 'package:car_wash_customer_app/app/services/endpoints.dart';

/// Server copy of the customer's saved addresses.
///
/// The app still keeps a local cache (see `BookSlotController`) so the booking
/// flow works offline; these calls only keep the two in sync.
class AddressRepository {
  Future<Response> getMyAddresses() {
    return ApiService.get(
      EndPoints.apiGetMyAddresses,
      requireAuthToken: true,
    );
  }

  /// Creates the address, or updates it when its id already exists.
  Future<Response> saveAddress(SavedLocation location) {
    return ApiService.post(
      EndPoints.apiCustomerAddresses,
      location.toServerJson(),
      requireAuthToken: true,
    );
  }

  Future<Response> updateAddress(SavedLocation location) {
    return ApiService.put(
      '${EndPoints.apiCustomerAddresses}/${location.id}',
      location.toServerJson(),
      requireAuthToken: true,
    );
  }

  Future<Response> deleteAddress(String id) {
    return ApiService.delete(
      '${EndPoints.apiCustomerAddresses}/$id',
      requireAuthToken: true,
    );
  }
}
