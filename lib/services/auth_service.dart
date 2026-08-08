import 'package:flutter/material.dart';
import '../core/supabase_client.dart';
import '../data/models.dart';

class AuthService extends ChangeNotifier {
  Profile? _currentProfile;
  bool _isLoading = false;
  String? _errorMessage;

  Profile? get currentProfile => _currentProfile;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Mock roles and permissions for fallback demonstration
  static final Role superAdminRole = Role(id: 'r-super-admin', name: 'super_admin', description: 'Highest Administrative Access');
  static final Role adminRole = Role(id: 'r-admin', name: 'admin', description: 'Administrative Staff');
  
  static final List<Permission> allPermissions = [
    Permission(id: 'p1', name: 'view_dashboard', description: 'View dashboard overview'),
    Permission(id: 'p2', name: 'manage_customers', description: 'Create, update, and delete customers'),
    Permission(id: 'p3', name: 'manage_service_categories', description: 'Manage service categories'),
    Permission(id: 'p4', name: 'manage_services', description: 'Manage individual services'),
    Permission(id: 'p5', name: 'manage_requests', description: 'Manage service requests'),
    Permission(id: 'p6', name: 'manage_quotations', description: 'Manage quotations'),
    Permission(id: 'p7', name: 'manage_bookings', description: 'Manage customer bookings'),
    Permission(id: 'p8', name: 'manage_service_professionals', description: 'Manage service professionals'),
    Permission(id: 'p9', name: 'manage_payments', description: 'Manage billing and payments'),
    Permission(id: 'p10', name: 'manage_reviews', description: 'Manage customer ratings and reviews'),
    Permission(id: 'p11', name: 'manage_notifications', description: 'Manage and trigger system notifications'),
    Permission(id: 'p12', name: 'view_reports', description: 'Access revenue and usage reports'),
    Permission(id: 'p13', name: 'manage_settings', description: 'Update system wide configuration settings'),
    Permission(id: 'p14', name: 'manage_admins', description: 'Add, edit, deactivate admins and permissions'),
  ];

  // In-Memory Mock Users for Demo
  static final Profile mockSuperAdmin = Profile(
    id: 'u-super-admin',
    email: 'superadmin@psfm.com',
    fullName: 'Alex Vance (Super Admin)',
    role: superAdminRole,
    status: 'active',
    permissions: allPermissions,
    createdAt: DateTime.now().subtract(const Duration(days: 30)),
    updatedAt: DateTime.now(),
    lastActivity: DateTime.now(),
  );

  static final Profile mockRestrictedAdmin = Profile(
    id: 'u-restricted-admin',
    email: 'staff@psfm.com',
    fullName: 'Jane Smith (Restricted Admin)',
    role: adminRole,
    status: 'active',
    permissions: [
      allPermissions.firstWhere((p) => p.name == 'view_dashboard'),
      allPermissions.firstWhere((p) => p.name == 'manage_requests'),
      allPermissions.firstWhere((p) => p.name == 'manage_quotations'),
      allPermissions.firstWhere((p) => p.name == 'manage_bookings'),
      allPermissions.firstWhere((p) => p.name == 'manage_customers'),
    ],
    createdAt: DateTime.now().subtract(const Duration(days: 15)),
    updatedAt: DateTime.now(),
    lastActivity: DateTime.now().subtract(const Duration(minutes: 10)),
  );

  AuthService() {
    _initUser();
  }

  void _initUser() {
    if (!SupabaseConfig.isConfigured) {
      // Default to Super Admin in Mock Mode
      _currentProfile = mockSuperAdmin;
      notifyListeners();
      return;
    }

    // Set up auth state change listener if Supabase is available
    SupabaseConfig.client.auth.onAuthStateChange.listen((data) async {
      final session = data.session;
      if (session != null) {
        await fetchProfile(session.user.id);
      } else {
        _currentProfile = null;
        notifyListeners();
      }
    });
  }

  bool hasPermission(String permissionName) {
    if (_currentProfile == null) return false;
    if (_currentProfile!.role.name == 'super_admin') return true;
    return _currentProfile!.permissions.any((p) => p.name == permissionName);
  }

  Future<void> fetchProfile(String userId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (!SupabaseConfig.isConfigured) {
        // Mock profile fetch
        if (userId == 'u-super-admin') {
          _currentProfile = mockSuperAdmin;
        } else {
          _currentProfile = mockRestrictedAdmin;
        }
        _isLoading = false;
        notifyListeners();
        return;
      }

      final client = SupabaseConfig.client;
      // Fetch user profile and their role
      final profileRes = await client
          .from('profiles')
          .select('*, roles(*)')
          .eq('id', userId)
          .single();

      // Fetch granular permissions assigned directly to this profile
      final List<Permission> granularPerms = [];
      final permissionsRes = await client
          .from('profile_permissions')
          .select('permissions(*)')
          .eq('profile_id', userId);

      if (permissionsRes != null) {
        for (var row in permissionsRes as List) {
          if (row['permissions'] != null) {
            granularPerms.add(Permission.fromJson(row['permissions']));
          }
        }
      }

      _currentProfile = Profile.fromJson(profileRes, granularPermissions: granularPerms);
      
      // Update last activity
      await client.from('profiles').update({
        'updated_at': DateTime.now().toIso8601String()
      }).eq('id', userId);

    } catch (e) {
      _errorMessage = e.toString();
      _currentProfile = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (!SupabaseConfig.isConfigured) {
        await Future.delayed(const Duration(milliseconds: 800)); // Simulate delay
        if (email == 'superadmin@psfm.com') {
          _currentProfile = mockSuperAdmin;
          _isLoading = false;
          notifyListeners();
          return true;
        } else if (email == 'staff@psfm.com') {
          _currentProfile = mockRestrictedAdmin;
          _isLoading = false;
          notifyListeners();
          return true;
        } else {
          throw Exception('Invalid mock credentials. Try superadmin@psfm.com or staff@psfm.com');
        }
      }

      final response = await SupabaseConfig.client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user != null) {
        await fetchProfile(response.user!.id);
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    if (SupabaseConfig.isConfigured) {
      await SupabaseConfig.client.auth.signOut();
    }
    _currentProfile = null;
    notifyListeners();
  }

  // Helper for demo UI to swap roles
  void switchDemoRole(bool toSuperAdmin) {
    if (!SupabaseConfig.isConfigured) {
      _currentProfile = toSuperAdmin ? mockSuperAdmin : mockRestrictedAdmin;
      notifyListeners();
    }
  }
}
