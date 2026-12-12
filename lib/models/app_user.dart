class AppUser {
  const AppUser({required this.id, required this.name, required this.phone});

  final String id;
  final String name;

  /// رقم محلي بصيغة 09XXXXXXXX
  final String phone;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'phone': phone};

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'] as String,
        name: j['name'] as String,
        phone: j['phone'] as String,
      );
}
