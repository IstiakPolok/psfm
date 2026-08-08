import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/admin_service.dart';
import '../services/auth_service.dart';
import '../data/models.dart';

class AdminManagementPage extends StatefulWidget {
  const AdminManagementPage({super.key});

  @override
  State<AdminManagementPage> createState() => _AdminManagementPageState();
}

class _AdminManagementPageState extends State<AdminManagementPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AdminService>(context, listen: false).loadAdmins();
    });
  }

  void _showAddAdminDialog() {
    showDialog(
      context: context,
      builder: (context) => const AddAdminDialog(),
    );
  }

  void _showPermissionsDialog(Profile admin) {
    showDialog(
      context: context,
      builder: (context) => ManagePermissionsDialog(admin: admin),
    );
  }

  void _showViewAdminDialog(Profile admin) {
    showDialog(
      context: context,
      builder: (context) => ViewAdminDialog(admin: admin),
    );
  }

  @override
  Widget build(BuildContext context) {
    final adminService = Provider.of<AdminService>(context);
    final authService = Provider.of<AuthService>(context);
    final isSuperAdmin = authService.currentProfile?.role.name == 'super_admin';

    return Container(
      padding: const EdgeInsets.all(40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Admins',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Manage platform administrators and granular access permissions.',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                  ),
                ],
              ),
              if (isSuperAdmin)
                ElevatedButton.icon(
                  onPressed: _showAddAdminDialog,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Admin'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    backgroundColor: const Color(0xFF0072ff),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 32),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.01),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: adminService.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : adminService.admins.isEmpty
                      ? const Center(child: Text('No administrators found.'))
                      : SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SingleChildScrollView(
                            child: DataTable(
                              columnSpacing: 24,
                              horizontalMargin: 24,
                              headingRowHeight: 56,
                              dataRowMaxHeight: 72,
                              headingTextStyle: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF475569),
                              ),
                              columns: const [
                                DataColumn(label: Text('Name')),
                                DataColumn(label: Text('Email')),
                                DataColumn(label: Text('Role')),
                                DataColumn(label: Text('Status')),
                                DataColumn(label: Text('Permissions')),
                                DataColumn(label: Text('Created At')),
                                DataColumn(label: Text('Last Activity')),
                                DataColumn(label: Text('Actions')),
                              ],
                              rows: adminService.admins.map((admin) {
                                final isTargetSuperAdmin = admin.role.name == 'super_admin';
                                
                                return DataRow(
                                  cells: [
                                    DataCell(
                                      Text(
                                        admin.fullName,
                                        style: const TextStyle(fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                    DataCell(Text(admin.email)),
                                    DataCell(
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: isTargetSuperAdmin ? Colors.purple.shade50 : Colors.blue.shade50,
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          admin.role.name == 'super_admin' ? 'Super Admin' : 'Admin',
                                          style: TextStyle(
                                            color: isTargetSuperAdmin ? Colors.purple.shade700 : Colors.blue.shade700,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: admin.isActive ? Colors.green.shade50 : Colors.red.shade50,
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          admin.isActive ? 'Active' : 'Inactive',
                                          style: TextStyle(
                                            color: admin.isActive ? Colors.green.shade700 : Colors.red.shade700,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      SizedBox(
                                        width: 200,
                                        child: Text(
                                          isTargetSuperAdmin
                                              ? 'All Permissions'
                                              : admin.permissions.map((p) => p.name).join(', '),
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                                        ),
                                      ),
                                    ),
                                    DataCell(Text(
                                        '${admin.createdAt.year}-${admin.createdAt.month.toString().padLeft(2, '0')}-${admin.createdAt.day.toString().padLeft(2, '0')}')),
                                    DataCell(Text(admin.lastActivity != null
                                        ? '${admin.lastActivity!.hour.toString().padLeft(2, '0')}:${admin.lastActivity!.minute.toString().padLeft(2, '0')}'
                                        : 'Never')),
                                    DataCell(
                                      Row(
                                        children: [
                                          IconButton(
                                            icon: const Icon(Icons.visibility_outlined, size: 20),
                                            tooltip: 'View details',
                                            onPressed: () => _showViewAdminDialog(admin),
                                          ),
                                          if (isSuperAdmin && !isTargetSuperAdmin) ...[
                                            IconButton(
                                              icon: const Icon(Icons.security_outlined, size: 20),
                                              tooltip: 'Manage Permissions',
                                              onPressed: () => _showPermissionsDialog(admin),
                                            ),
                                            IconButton(
                                              icon: Icon(
                                                admin.isActive ? Icons.toggle_on : Icons.toggle_off,
                                                color: admin.isActive ? Colors.green : Colors.grey,
                                                size: 24,
                                              ),
                                              tooltip: admin.isActive ? 'Deactivate' : 'Activate',
                                              onPressed: () {
                                                adminService.toggleAdminStatus(admin.id, admin.status);
                                              },
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                        ),
            ),
          ),
        ],
      ),
    );
  }
}

class ViewAdminDialog extends StatelessWidget {
  final Profile admin;
  const ViewAdminDialog({super.key, required this.admin});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(admin.fullName),
      content: SizedBox(
        width: 450,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _rowInfo('Email', admin.email),
            _rowInfo('Role', admin.role.name.toUpperCase()),
            _rowInfo('Status', admin.isActive ? 'Active' : 'Inactive'),
            _rowInfo('Created At', admin.createdAt.toLocal().toString()),
            _rowInfo('Last Activity', admin.lastActivity?.toLocal().toString() ?? 'Never'),
            const SizedBox(height: 16),
            const Text('Assigned Granular Permissions:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: admin.role.name == 'super_admin'
                  ? [
                      Chip(
                        label: const Text('ALL_PERMISSIONS', style: TextStyle(fontSize: 11)),
                        backgroundColor: Colors.purple.shade50,
                      )
                    ]
                  : admin.permissions.map((p) => Chip(
                        label: Text(p.name, style: const TextStyle(fontSize: 11)),
                        backgroundColor: Colors.blue.shade50,
                      )).toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
      ],
    );
  }

  Widget _rowInfo(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        children: [
          SizedBox(width: 120, child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black54))),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

class AddAdminDialog extends StatefulWidget {
  const AddAdminDialog({super.key});

  @override
  State<AddAdminDialog> createState() => _AddAdminDialogState();
}

class _AddAdminDialogState extends State<AddAdminDialog> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String _selectedRole = 'admin';
  final List<String> _selectedPermissionIds = [];

  @override
  Widget build(BuildContext context) {
    final adminService = Provider.of<AdminService>(context);
    
    return AlertDialog(
      title: const Text('Add New Administrator'),
      content: SizedBox(
        width: 600,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _fullNameController,
                  decoration: const InputDecoration(labelText: 'Full Name', hintText: 'e.g. John Doe'),
                  validator: (val) => val != null && val.isNotEmpty ? null : 'Required',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(labelText: 'Email Address', hintText: 'e.g. johndoe@psfm.com'),
                  validator: (val) => val != null && val.contains('@') ? null : 'Invalid email',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password'),
                  validator: (val) => val != null && val.length >= 6 ? null : 'Must be at least 6 characters',
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _selectedRole,
                  decoration: const InputDecoration(labelText: 'Primary Role'),
                  items: const [
                    DropdownMenuItem(value: 'super_admin', child: Text('Super Admin')),
                    DropdownMenuItem(value: 'admin', child: Text('Granular Admin')),
                  ],
                  onChanged: (val) {
                    setState(() {
                      _selectedRole = val ?? 'admin';
                    });
                  },
                ),
                const SizedBox(height: 20),
                if (_selectedRole == 'admin') ...[
                  const Text('Select Admin Permissions:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Container(
                    height: 200,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ListView.builder(
                      itemCount: adminService.permissions.length,
                      itemBuilder: (context, index) {
                        final perm = adminService.permissions[index];
                        final isChecked = _selectedPermissionIds.contains(perm.id);
                        
                        return CheckboxListTile(
                          title: Text(perm.name),
                          subtitle: Text(perm.description, style: const TextStyle(fontSize: 11)),
                          value: isChecked,
                          onChanged: (val) {
                            setState(() {
                              if (val == true) {
                                _selectedPermissionIds.add(perm.id);
                              } else {
                                _selectedPermissionIds.remove(perm.id);
                              }
                            });
                          },
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () async {
            if (!_formKey.currentState!.validate()) return;
            
            final success = await adminService.createAdmin(
              email: _emailController.text.trim(),
              password: _passwordController.text,
              fullName: _fullNameController.text.trim(),
              roleName: _selectedRole,
              permissionIds: _selectedRole == 'super_admin' ? [] : _selectedPermissionIds,
            );

            if (success && mounted) {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Admin created successfully!'), backgroundColor: Colors.green),
              );
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class ManagePermissionsDialog extends StatefulWidget {
  final Profile admin;
  const ManagePermissionsDialog({super.key, required this.admin});

  @override
  State<ManagePermissionsDialog> createState() => _ManagePermissionsDialogState();
}

class _ManagePermissionsDialogState extends State<ManagePermissionsDialog> {
  final List<String> _tempPermissionIds = [];

  @override
  void initState() {
    super.initState();
    _tempPermissionIds.addAll(widget.admin.permissions.map((p) => p.id));
  }

  @override
  Widget build(BuildContext context) {
    final adminService = Provider.of<AdminService>(context);

    return AlertDialog(
      title: Text('Edit permissions for ${widget.admin.fullName}'),
      content: SizedBox(
        width: 500,
        height: 350,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Email: ${widget.admin.email}', style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: adminService.permissions.length,
                itemBuilder: (context, index) {
                  final perm = adminService.permissions[index];
                  // Exclude manage_admins permission so normal admin cannot be granted this
                  if (perm.name == 'manage_admins') return const SizedBox.shrink();
                  
                  final isChecked = _tempPermissionIds.contains(perm.id);

                  return CheckboxListTile(
                    title: Text(perm.name),
                    subtitle: Text(perm.description, style: const TextStyle(fontSize: 11)),
                    value: isChecked,
                    onChanged: (val) {
                      setState(() {
                        if (val == true) {
                          _tempPermissionIds.add(perm.id);
                        } else {
                          _tempPermissionIds.remove(perm.id);
                        }
                      });
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () async {
            final success = await adminService.updateAdminPermissions(widget.admin.id, _tempPermissionIds);
            if (success && mounted) {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Permissions updated successfully!'), backgroundColor: Colors.green),
              );
            }
          },
          child: const Text('Apply Changes'),
        ),
      ],
    );
  }
}
