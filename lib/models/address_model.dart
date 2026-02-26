// lib/models/address_model.dart

class Address {
  final int id;
  final String name; // "المنزل"، "المكتب"
  final String addressLine1; // تفاصيل العنوان
  final String city;
  final String phoneNumber;
  final String? latitude; // قد يكون null
  final String? longitude; // قد يكون null

  Address({
    required this.id,
    required this.name,
    required this.addressLine1,
    required this.city,
    required this.phoneNumber,
    this.latitude,
    this.longitude,
  });

  // دالة لتحويل الـ JSON القادم من Laravel إلى كائن Address
  factory Address.fromJson(Map<String, dynamic> json) {
    return Address(
      id: json['id'],
      name: json['name'],
      addressLine1: json['address_line_1'],
      city: json['city'],
      phoneNumber: json['phone_number'],
      latitude: json['latitude'],
      longitude: json['longitude'],
    );
  }
}