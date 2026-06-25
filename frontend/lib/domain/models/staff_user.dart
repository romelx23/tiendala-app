class StaffUser {
  const StaffUser({
    required this.userId,
    required this.username,
    required this.displayName,
    required this.role,
    required this.active,
    required this.createdAt,
  });

  final String userId;
  final String username;
  final String displayName;
  final String role;
  final bool active;
  final String createdAt;

  bool get isOwner => role == 'owner';

  factory StaffUser.fromMap(Map<String, Object?> map) {
    return StaffUser(
      userId: map['user_id'] as String,
      username: map['username'] as String,
      displayName: map['display_name'] as String,
      role: map['role'] as String,
      active: (map['active'] as int? ?? 1) == 1,
      createdAt: map['created_at'] as String,
    );
  }
}
