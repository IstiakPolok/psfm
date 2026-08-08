import 'dart:convert';

class Role {
  final String id;
  final String name;
  final String description;

  Role({
    required this.id,
    required this.name,
    required this.description,
  });

  factory Role.fromJson(Map<String, dynamic> json) {
    return Role(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
      };
}

class Permission {
  final String id;
  final String name;
  final String description;

  Permission({
    required this.id,
    required this.name,
    required this.description,
  });

  factory Permission.fromJson(Map<String, dynamic> json) {
    return Permission(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
      };
}

class Profile {
  final String id;
  final String email;
  final String fullName;
  final Role role;
  final String status;
  final List<Permission> permissions;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? lastActivity;

  Profile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    required this.status,
    required this.permissions,
    required this.createdAt,
    required this.updatedAt,
    this.lastActivity,
  });

  bool get isActive => status == 'active';

  factory Profile.fromJson(Map<String, dynamic> json, {List<Permission> granularPermissions = const []}) {
    return Profile(
      id: json['id'] as String,
      email: json['email'] as String,
      fullName: json['full_name'] ?? '',
      role: Role.fromJson(json['roles'] ?? json['role'] ?? {'id': '', 'name': 'customer'}),
      status: json['status'] ?? 'active',
      permissions: granularPermissions,
      createdAt: DateTime.parse(json['created_at'] ?? DateTime.now().toIso8601String()),
      updatedAt: DateTime.parse(json['updated_at'] ?? DateTime.now().toIso8601String()),
      lastActivity: json['last_activity'] != null ? DateTime.parse(json['last_activity']) : null,
    );
  }

  Profile copyWith({
    String? id,
    String? email,
    String? fullName,
    Role? role,
    String? status,
    List<Permission>? permissions,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? lastActivity,
  }) {
    return Profile(
      id: id ?? this.id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      status: status ?? this.status,
      permissions: permissions ?? this.permissions,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastActivity: lastActivity ?? this.lastActivity,
    );
  }
}

class AdminActivityLog {
  final String id;
  final String adminId;
  final String adminEmail;
  final String adminName;
  final String action;
  final String entityType;
  final String? entityId;
  final String description;
  final DateTime createdAt;

  AdminActivityLog({
    required this.id,
    required this.adminId,
    required this.adminEmail,
    required this.adminName,
    required this.action,
    required this.entityType,
    this.entityId,
    required this.description,
    required this.createdAt,
  });

  factory AdminActivityLog.fromJson(Map<String, dynamic> json) {
    final profiles = json['profiles'] as Map<String, dynamic>?;
    return AdminActivityLog(
      id: json['id'] as String,
      adminId: json['admin_id'] as String,
      adminEmail: profiles?['email'] ?? '',
      adminName: profiles?['full_name'] ?? 'System',
      action: json['action'] as String,
      entityType: json['entity_type'] as String,
      entityId: json['entity_id'] as String?,
      description: json['description'] as String,
      createdAt: DateTime.parse(json['created_at'] ?? DateTime.now().toIso8601String()),
    );
  }
}
