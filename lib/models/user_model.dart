class AppUser {
  final String id;
  final String email;
  final String role;
  final bool isActive;

  AppUser({
    required this.id,
    required this.email,
    required this.role,
    required this.isActive,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json["_id"],
      email: json["email"],
      role: json["role"],
      isActive: json["isActive"] ?? true,
    );
  }
}
