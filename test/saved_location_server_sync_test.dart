import 'package:car_wash_customer_app/app/models/booking%20slot/saved_location_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fromServerJson reads the snake_case columns of /customer-addresses', () {
    final location = SavedLocation.fromServerJson({
      'id': 'addr-1',
      'label': 'Home',
      'address': 'King Fahd Rd',
      'latitude': '21.4858',
      'longitude': 39.1925,
      'house_no': '12',
      'landmark': 'Blue tower',
      'phone_number': '+966500000000',
      'pincode': '21577',
    });

    expect(location.id, 'addr-1');
    expect(location.label, 'Home');
    expect(location.address, 'King Fahd Rd');
    expect(location.latitude, 21.4858);
    expect(location.longitude, 39.1925);
    expect(location.houseNo, '12');
    expect(location.landmark, 'Blue tower');
    expect(location.phoneNumber, '+966500000000');
    expect(location.pincode, '21577');
  });

  test('toServerJson keeps the local id so the sync is idempotent', () {
    final location = SavedLocation(
      id: '1733650000000',
      label: 'Work',
      address: 'Olaya St',
      latitude: 24.7136,
      longitude: 46.6753,
      houseNo: '5',
      phoneNumber: '+966511111111',
    );

    final json = location.toServerJson();

    expect(json['id'], '1733650000000');
    expect(json['label'], 'Work');
    expect(json['house_no'], '5');
    expect(json['phone_number'], '+966511111111');
  });
}
