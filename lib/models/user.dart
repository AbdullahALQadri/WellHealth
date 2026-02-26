class User {
  final int id;
  final String name;
  final String email;
  final String phone;
  final String role; // 'client', 'admin', 'kitchen', 'driver'

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      // تعيين role افتراضي في حالة عدم وروده
      role: json['role'] ?? 'client', 
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'role': role,
    };
  }
}
