import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/supabase_client.dart';
import '../services/auth_service.dart';
import 'admin_management_page.dart';
import 'activity_logs_page.dart';

class DashboardShell extends StatefulWidget {
  const DashboardShell({super.key});

  @override
  State<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<DashboardShell> {
  String _currentRoute = 'Dashboard';

  // Navigation Items with required permission and icons
  final List<Map<String, dynamic>> _navItems = [
    {
      'title': 'Dashboard',
      'icon': Icons.dashboard_outlined,
      'permission': 'view_dashboard',
    },
    {
      'title': 'Customers',
      'icon': Icons.people_outline,
      'permission': 'manage_customers',
    },
    {
      'title': 'Requests',
      'icon': Icons.assignment_outlined,
      'permission': 'manage_requests',
    },
    {
      'title': 'Quotations',
      'icon': Icons.request_quote_outlined,
      'permission': 'manage_quotations',
    },
    {
      'title': 'Bookings',
      'icon': Icons.book_online_outlined,
      'permission': 'manage_bookings',
    },
    {
      'title': 'Technicians',
      'icon': Icons.engineering_outlined,
      'permission': 'manage_service_professionals',
    },
    {
      'title': 'Services',
      'icon': Icons.construction_outlined,
      'permission': 'manage_services',
    },
    {
      'title': 'Categories',
      'icon': Icons.category_outlined,
      'permission': 'manage_service_categories',
    },
    {
      'title': 'Payments',
      'icon': Icons.payment_outlined,
      'permission': 'manage_payments',
    },
    {
      'title': 'Reviews',
      'icon': Icons.rate_review_outlined,
      'permission': 'manage_reviews',
    },
    {
      'title': 'Admins',
      'icon': Icons.admin_panel_settings_outlined,
      'permission': 'manage_admins',
    },
    {
      'title': 'Roles & Permissions',
      'icon': Icons.security_outlined,
      'permission': 'manage_admins',
    },
    {
      'title': 'Activity Logs',
      'icon': Icons.history_outlined,
      'permission': 'manage_admins',
    },
    {
      'title': 'Settings',
      'icon': Icons.settings_outlined,
      'permission': 'manage_settings',
    },
  ];

  Widget _buildContent(String route) {
    switch (route) {
      case 'Admins':
        return const AdminManagementPage();
      case 'Activity Logs':
        return const ActivityLogsPage();
      default:
        return _buildPlaceholderPage(route);
    }
  }

  Widget _buildPlaceholderPage(String route) {
    return Container(
      padding: const EdgeInsets.all(40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            route,
            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
          ),
          const SizedBox(height: 16),
          Text(
            'Welcome to the $route Management Module.',
            style: const TextStyle(fontSize: 16, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 40),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.02),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.lock_open, size: 64, color: Colors.blue.shade100),
                    const SizedBox(height: 16),
                    Text(
                      'Access Authorized',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blue.shade900),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'You have the appropriate permissions to view this screen.',
                      style: TextStyle(color: Color(0xFF64748B)),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final user = authService.currentProfile;

    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Filter menu items by permissions
    final allowedNavItems = _navItems.where((item) {
      return authService.hasPermission(item['permission']);
    }).toList();

    // Fallback if current route is not allowed
    if (!allowedNavItems.any((item) => item['title'] == _currentRoute)) {
      if (allowedNavItems.isNotEmpty) {
        _currentRoute = allowedNavItems.first['title'];
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Row(
        children: [
          // Sidebar
          Container(
            width: 280,
            color: const Color(0xFF0F172A),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.blueAccent.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.shield, color: Colors.blueAccent, size: 24),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'PSFM Control',
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),

                // User Info
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: Colors.blueAccent,
                          child: Text(
                            user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : 'U',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user.role.name.toUpperCase().replaceAll('_', ' '),
                                style: const TextStyle(color: Colors.blueAccent, fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Navigation items list
                Expanded(
                  child: ListView.builder(
                    itemCount: allowedNavItems.length,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemBuilder: (context, index) {
                      final item = allowedNavItems[index];
                      final isSelected = _currentRoute == item['title'];
                      
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _currentRoute = item['title'];
                            });
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: isSelected ? Colors.blueAccent.withOpacity(0.15) : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  item['icon'],
                                  color: isSelected ? Colors.white : Colors.white60,
                                  size: 20,
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  item['title'],
                                  style: TextStyle(
                                    color: isSelected ? Colors.white : Colors.white70,
                                    fontSize: 14,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Mock Mode Info & Switch Role Helper (for presentation)
                if (!SupabaseConfig.isConfigured)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.amber.withOpacity(0.2)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 16),
                              SizedBox(width: 6),
                              Text('Demo Sandbox', style: TextStyle(color: Colors.amber, fontSize: 12, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: () {
                              authService.switchDemoRole(user.role.name != 'super_admin');
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.amber,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                            child: Text(user.role.name == 'super_admin' ? 'Switch to Staff' : 'Switch to Super Admin'),
                          )
                        ],
                      ),
                    ),
                  ),

                // Logout
                const Divider(color: Colors.white12, height: 1),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: InkWell(
                    onTap: () => authService.logout(),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: const Row(
                        children: [
                          Icon(Icons.logout, color: Colors.redAccent, size: 20),
                          SizedBox(width: 12),
                          Text(
                            'Logout',
                            style: TextStyle(color: Colors.redAccent, fontSize: 14, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Main Content
          Expanded(
            child: _buildContent(_currentRoute),
          ),
        ],
      ),
    );
  }
}
