class SavedLocation {
  final String id;
  final String label; // Home, Work, Other
  final String address;
  final double latitude;
  final double longitude;
  final String houseNo;
  final String? landmark; // Optional
  final String phoneNumber;
  final String? pincode;

  SavedLocation({
    required this.id,
    required this.label,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.houseNo,
    this.landmark,
    required this.phoneNumber,
    this.pincode,
  });

  // Convert to JSON for storage
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'label': label,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'houseNo': houseNo,
      'landmark': landmark,
      'phoneNumber': phoneNumber,
      'pincode': pincode,
    };
  }

  // Create from JSON
  factory SavedLocation.fromJson(Map<String, dynamic> json) {
    return SavedLocation(
      id: json['id'] ?? '',
      label: json['label'] ?? 'Other',
      address: json['address'] ?? '',
      latitude: json['latitude'] ?? 0.0,
      longitude: json['longitude'] ?? 0.0,
      houseNo: json['houseNo'] ?? '',
      landmark: json['landmark'],
      phoneNumber: json['phoneNumber'] ?? '',
      pincode: json['pincode']?.toString(),
    );
  }

  /// Row returned by `/customer-addresses` (snake_case).
  factory SavedLocation.fromServerJson(Map<String, dynamic> json) {
    return SavedLocation(
      id: (json['id'] ?? '').toString(),
      label: (json['label'] ?? 'Other').toString(),
      address: (json['address'] ?? '').toString(),
      latitude: _asDouble(json['latitude']),
      longitude: _asDouble(json['longitude']),
      houseNo: (json['house_no'] ?? '').toString(),
      landmark: json['landmark']?.toString(),
      phoneNumber: (json['phone_number'] ?? '').toString(),
      pincode: json['pincode']?.toString(),
    );
  }

  /// Payload for `/customer-addresses` (snake_case, id kept so an address
  /// created offline keeps the same id on the server).
  Map<String, dynamic> toServerJson() {
    return {
      'id': id,
      'label': label,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'house_no': houseNo,
      'landmark': landmark,
      'phone_number': phoneNumber,
      'pincode': pincode,
    };
  }

  static double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  // Copy with method for updates
  SavedLocation copyWith({
    String? id,
    String? label,
    String? address,
    double? latitude,
    double? longitude,
    String? houseNo,
    String? landmark,
    String? phoneNumber,
    String? pincode,
  }) {
    return SavedLocation(
      id: id ?? this.id,
      label: label ?? this.label,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      houseNo: houseNo ?? this.houseNo,
      landmark: landmark ?? this.landmark,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      pincode: pincode ?? this.pincode,
    );
  }
}
