import 'package:flutter/material.dart';
import '../core/supabase_client.dart';
import '../data/models.dart';
import 'auth_service.dart';

class AdminService extends ChangeNotifier {
  final AuthService authService;
  
  List<Profile> _admins = [];
  List<Role> _roles = [];
  List<Permission> _permissions = [];
  List<AdminActivityLog> _logs = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<Profile> get admins => _admins;
  List<Role> get roles => _roles;
  List<Permission> get permissions => _permissions;
  List<AdminActivityLog> get logs => _logs;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // In-Memory Database for Mock Mode
  final List<Profile> _mockAdmins = [];
  final List<AdminActivityLog> _mockLogs = [];

  AdminService(this.authService) {
    _initMockData();
  }

  void _initMockData() {
    _permissions = List.from(AuthService.allPermissions);
    
    _roles = [
      AuthService.superAdminRole,
      AuthService.adminRole,
      Role(id: 'r-customer', name: 'customer', description: 'Regular Customer'),
      Role(id: 'r-pro', name: 'service_professional', description: 'Technician/Service Provider'),
    ];

    // Seed mock admins
    _mockAdmins.addAll([
      AuthService.mockSuperAdmin,
      AuthService.mockRestrictedAdmin,
      Profile(
        id: 'u-admin-2',
        email: 'finance@psfm.com',
        fullName: 'Robert Miller (Finance Admin)',
        role: AuthService.adminRole,
        status: 'active',
        permissions: [
          _permissions.firstWhere((p) => p.name == 'view_dashboard'),
          _permissions.firstWhere((p) => p.name == 'manage_payments'),
          _permissions.firstWhere((p) => p.name == 'view_reports'),
        ],
        createdAt: DateTime.now().subtract(const Duration(days: 45)),
        updatedAt: DateTime.now().subtract(const Duration(hours: 2)),
        lastActivity: DateTime.now().subtract(const Duration(hours: 2, minutes: 15)),
      ),
      Profile(
        id: 'u-admin-3',
        email: 'support@psfm.com',
        fullName: 'Emily Davis (Support)',
        role: AuthService.adminRole,
        status: 'inactive',
        permissions: [
          _permissions.firstWhere((p) => p.name == 'view_dashboard'),
          _permissions.firstWhere((p) => p.name == 'manage_customers'),
          _permissions.firstWhere((p) => p.name == 'manage_reviews'),
        ],
        createdAt: DateTime.now().subtract(const Duration(days: 60)),
        updatedAt: DateTime.now().subtract(const Duration(days: 5)),
        lastActivity: DateTime.now().subtract(const Duration(days: 5, hours: 4)),
      ),
    ]);

    // Seed mock activity logs
    _mockLogs.addAll([
      AdminActivityLog(
        id: 'log-1',
        adminId: 'u-super-admin',
        adminEmail: 'superadmin@psfm.com',
        adminName: 'Alex Vance (Super Admin)',
        action: 'CREATE',
        entityType: 'admin',
        entityId: 'u-restricted-admin',
        description: 'Created admin account staff@psfm.com',
        createdAt: DateTime.now().subtract(const Duration(days: 15)),
      ),
      AdminActivityLog(
        id: 'log-2',
        adminId: 'u-super-admin',
        adminEmail: 'superadmin@psfm.com',
        adminName: 'Alex Vance (Super Admin)',
        action: 'UPDATE',
        entityType: 'permissions',
        entityId: 'u-restricted-admin',
        description: 'Updated permissions for staff@psfm.com',
        createdAt: DateTime.now().subtract(const Duration(days: 15, hours: 1)),
      ),
      AdminActivityLog(
        id: 'log-3',
        adminId: 'u-restricted-admin',
        adminEmail: 'staff@psfm.com',
        adminName: 'Jane Smith (Restricted Admin)',
        action: 'UPDATE',
        entityType: 'request',
        entityId: 'REQ-000123',
        description: 'Changed request REQ-000123 status to CONFIRMED',
        createdAt: DateTime.now().subtract(const Duration(minutes: 45)),
      ),
      AdminActivityLog(
        id: 'log-4',
        adminId: 'u-restricted-admin',
        adminEmail: 'staff@psfm.com',
        adminName: 'Jane Smith (Restricted Admin)',
        action: 'CREATE',
        entityType: 'quotation',
        entityId: 'QT-000123',
        description: 'Created quotation QT-000123',
        createdAt: DateTime.now().subtract(const Duration(minutes: 30)),
      ),
    ]);
  }

  Future<void> loadAdmins() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (!SupabaseConfig.isConfigured) {
        await Future.delayed(const Duration(milliseconds: 500));
        _admins = List.from(_mockAdmins);
        _isLoading = false;
        notifyListeners();
        return;
      }

      final client = SupabaseConfig.client;

      // Load all roles & permissions
      final rolesRes = await client.from('roles').select();
      _roles = (rolesRes as List).map((r) => Role.fromJson(r)).toList();

      final permissionsRes = await client.from('permissions').select();
      _permissions = (permissionsRes as List).map((p) => Permission.fromJson(p)).toList();

      // Fetch profiles with admin roles
      final profilesRes = await client
          .from('profiles')
          .select('*, roles(*)');

      final List<Profile> tempAdmins = [];
      for (var pJson in profilesRes as List) {
        final roleJson = pJson['roles'] as Map<String, dynamic>?;
        final roleName = roleJson?['name'] as String?;
        if (roleName != 'super_admin' && roleName != 'admin') {
          continue;
        }

        final profileId = pJson['id'] as String;
        
        // Load granular permissions for each profile
        final List<Permission> profilePerms = [];
        final pPermsRes = await client
            .from('profile_permissions')
            .select('permissions(*)')
            .eq('profile_id', profileId);

        for (var row in pPermsRes as List) {
          if (row['permissions'] != null) {
            profilePerms.add(Permission.fromJson(row['permissions']));
          }
        }
        tempAdmins.add(Profile.fromJson(pJson, granularPermissions: profilePerms));
      }

      _admins = tempAdmins;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadActivityLogs() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (!SupabaseConfig.isConfigured) {
        await Future.delayed(const Duration(milliseconds: 400));
        _logs = List.from(_mockLogs.reversed); // Latest first
        _isLoading = false;
        notifyListeners();
        return;
      }

      final res = await SupabaseConfig.client
          .from('admin_activity_logs')
          .select('*, profiles(*)')
          .order('created_at', ascending: false);

      _logs = (res as List).map((l) => AdminActivityLog.fromJson(l)).toList();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addActivityLog(String action, String entityType, String? entityId, String description) async {
    final currentAdmin = authService.currentProfile;
    if (currentAdmin == null) return;

    try {
      if (!SupabaseConfig.isConfigured) {
        final newLog = AdminActivityLog(
          id: 'log-${DateTime.now().millisecondsSinceEpoch}',
          adminId: currentAdmin.id,
          adminEmail: currentAdmin.email,
          adminName: currentAdmin.fullName,
          action: action,
          entityType: entityType,
          entityId: entityId,
          description: description,
          createdAt: DateTime.now(),
        );
        _mockLogs.add(newLog);
        return;
      }

      await SupabaseConfig.client.from('admin_activity_logs').insert({
        'admin_id': currentAdmin.id,
        'action': action,
        'entity_type': entityType,
        'entity_id': entityId,
        'description': description,
      });
    } catch (e) {
      print('Failed to write activity log: $e');
    }
  }

  Future<bool> createAdmin({
    required String email,
    required String password,
    required String fullName,
    required String roleName,
    required List<String> permissionIds,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (!SupabaseConfig.isConfigured) {
        await Future.delayed(const Duration(milliseconds: 600));
        
        final selectedRole = _roles.firstWhere((r) => r.name == roleName);
        final selectedPermissions = _permissions.where((p) => permissionIds.contains(p.id)).toList();
        
        final newAdmin = Profile(
          id: 'u-${DateTime.now().millisecondsSinceEpoch}',
          email: email,
          fullName: fullName,
          role: selectedRole,
          status: 'active',
          permissions: selectedPermissions,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        _mockAdmins.add(newAdmin);
        await addActivityLog('CREATE', 'admin', newAdmin.id, 'Created admin account $email');
        await loadAdmins();
        return true;
      }

      // Live Supabase RPC call to secure create_admin_user function
      await SupabaseConfig.client.rpc('create_admin_user', params: {
        'admin_email': email,
        'admin_password': password,
        'admin_full_name': fullName,
        'role_name': roleName,
        'permission_ids': permissionIds,
      });

      await loadAdmins();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> toggleAdminStatus(String profileId, String currentStatus) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final newStatus = currentStatus == 'active' ? 'inactive' : 'active';

    try {
      if (!SupabaseConfig.isConfigured) {
        await Future.delayed(const Duration(milliseconds: 300));
        final index = _mockAdmins.indexWhere((a) => a.id == profileId);
        if (index != -1) {
          final updated = _mockAdmins[index].copyWith(status: newStatus);
          _mockAdmins[index] = updated;
          await addActivityLog('UPDATE', 'admin', profileId, 'Changed admin status to ${newStatus.toUpperCase()}');
        }
        await loadAdmins();
        return true;
      }

      final client = SupabaseConfig.client;
      await client.from('profiles').update({'status': newStatus}).eq('id', profileId);
      
      // Log action
      final targetAdmin = _admins.firstWhere((a) => a.id == profileId);
      await addActivityLog('UPDATE', 'admin', profileId, 'Changed status of ${targetAdmin.email} to ${newStatus.toUpperCase()}');

      await loadAdmins();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateAdminPermissions(String profileId, List<String> permissionIds) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (!SupabaseConfig.isConfigured) {
        await Future.delayed(const Duration(milliseconds: 400));
        final index = _mockAdmins.indexWhere((a) => a.id == profileId);
        if (index != -1) {
          final selectedPermissions = _permissions.where((p) => permissionIds.contains(p.id)).toList();
          _mockAdmins[index] = _mockAdmins[index].copyWith(permissions: selectedPermissions);
          await addActivityLog('UPDATE', 'permissions', profileId, 'Updated permissions for ${_mockAdmins[index].email}');
        }
        await loadAdmins();
        return true;
      }

      final client = SupabaseConfig.client;
      
      // Delete old permissions
      await client.from('profile_permissions').delete().eq('profile_id', profileId);

      // Insert new ones
      if (permissionIds.isNotEmpty) {
        final inserts = permissionIds.map((pid) => {
          'profile_id': profileId,
          'permission_id': pid,
        }).toList();
        await client.from('profile_permissions').insert(inserts);
      }

      // Log action
      final targetAdmin = _admins.firstWhere((a) => a.id == profileId);
      await addActivityLog('UPDATE', 'permissions', profileId, 'Updated permissions for ${targetAdmin.email}');

      await loadAdmins();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
