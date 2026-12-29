import '../../core/utils/date_format.dart';

enum UserRole { customer, seller, admin }

class AppUser {
  const AppUser({
    required this.id,
    required this.phone,
    this.name = '',
    this.email,
    this.photoUrl,
    this.roles = const {UserRole.customer},
    required this.createdAt,
  });

  final String id;
  final String phone; // E.164, e.g. +962791234567
  final String name;
  final String? email;
  final String? photoUrl;
  final Set<UserRole> roles;
  final DateTime createdAt;

  bool get isAdmin => roles.contains(UserRole.admin);
  bool get isSeller => roles.contains(UserRole.seller);
  bool get hasProfile => name.trim().isNotEmpty;

  String get firstName => name.trim().split(' ').first;

  AppUser copyWith({
    String? name,
    String? email,
    String? photoUrl,
    String? phone,
    Set<UserRole>? roles,
  }) =>
      AppUser(
        id: id,
        phone: phone ?? this.phone,
        name: name ?? this.name,
        email: email ?? this.email,
        photoUrl: photoUrl ?? this.photoUrl,
        roles: roles ?? this.roles,
        createdAt: createdAt,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'phone': phone,
        'name': name,
        'email': email,
        'photoUrl': photoUrl,
        'roles': roles.map((r) => r.name).toList(),
        'createdAt': createdAt,
      };

  factory AppUser.fromMap(Map<String, dynamic> m) => AppUser(
        id: m['id'] as String,
        phone: (m['phone'] ?? '') as String,
        name: (m['name'] ?? '') as String,
        email: m['email'] as String?,
        photoUrl: m['photoUrl'] as String?,
        roles: ((m['roles'] as List?) ?? const ['customer'])
            .map((r) => UserRole.values.firstWhere(
                  (e) => e.name == r,
                  orElse: () => UserRole.customer,
                ))
            .toSet(),
        createdAt: AppDate.parse(m['createdAt']),
      );
}
