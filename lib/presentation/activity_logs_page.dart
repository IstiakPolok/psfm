import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/admin_service.dart';

class ActivityLogsPage extends StatefulWidget {
  const ActivityLogsPage({super.key});

  @override
  State<ActivityLogsPage> createState() => _ActivityLogsPageState();
}

class _ActivityLogsPageState extends State<ActivityLogsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AdminService>(context, listen: false).loadActivityLogs();
    });
  }

  @override
  Widget build(BuildContext context) {
    final adminService = Provider.of<AdminService>(context);

    return Container(
      padding: const EdgeInsets.all(40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Activity Logs',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Audit history of all administrative operations performed on the platform.',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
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
                  : adminService.logs.isEmpty
                      ? const Center(child: Text('No activity logs recorded.'))
                      : ListView.separated(
                          itemCount: adminService.logs.length,
                          separatorBuilder: (context, index) => const Divider(color: Color(0xFFE2E8F0), height: 1),
                          itemBuilder: (context, index) {
                            final log = adminService.logs[index];
                            
                            // Determine action color indicator
                            Color actionColor = Colors.grey;
                            IconData actionIcon = Icons.info_outline;
                            if (log.action == 'CREATE') {
                              actionColor = Colors.green;
                              actionIcon = Icons.add_circle_outline;
                            } else if (log.action == 'UPDATE') {
                              actionColor = Colors.blue;
                              actionIcon = Icons.edit_outlined;
                            } else if (log.action == 'DELETE') {
                              actionColor = Colors.red;
                              actionIcon = Icons.delete_outline;
                            }

                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                              leading: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: actionColor.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(actionIcon, color: actionColor, size: 20),
                              ),
                              title: Text(
                                log.description,
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF1E293B)),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4.0),
                                child: Row(
                                  children: [
                                    Text(
                                      'By: ${log.adminName} (${log.adminEmail})',
                                      style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                                    ),
                                    const SizedBox(width: 16),
                                    Container(
                                      width: 4,
                                      height: 4,
                                      decoration: BoxDecoration(color: Colors.grey.shade300, shape: BoxShape.circle),
                                    ),
                                    const SizedBox(width: 16),
                                    Text(
                                      'Target: ${log.entityType.toUpperCase()}${log.entityId != null ? ' (${log.entityId})' : ''}',
                                      style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              trailing: Text(
                                '${log.createdAt.year}-${log.createdAt.month.toString().padLeft(2, '0')}-${log.createdAt.day.toString().padLeft(2, '0')} '
                                '${log.createdAt.hour.toString().padLeft(2, '0')}:${log.createdAt.minute.toString().padLeft(2, '0')}',
                                style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                              ),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }
}
