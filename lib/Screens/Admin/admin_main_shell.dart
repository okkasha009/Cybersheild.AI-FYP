import 'package:cybershield_ai/Screens/Admin/screens/admin_calls_screen.dart';
import 'package:cybershield_ai/Screens/Admin/screens/admin_dashboard_screen.dart';
import 'package:cybershield_ai/Screens/Admin/screens/admin_images_screen.dart';
import 'package:cybershield_ai/Screens/Admin/screens/admin_support_chat_screen.dart';
import 'package:cybershield_ai/Screens/Admin/screens/admin_support_notifications_screen.dart';
import 'package:cybershield_ai/Screens/Admin/screens/admin_sms_screen.dart';
import 'package:cybershield_ai/Screens/Admin/screens/admin_support_threads_screen.dart';
import 'package:cybershield_ai/Screens/Admin/screens/admin_users_screen.dart';
import 'package:cybershield_ai/constant/colors/colors.dart';
import 'package:cybershield_ai/data/services/admin_service.dart';
import 'package:cybershield_ai/data/services/support_chat_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AdminMainShell extends StatefulWidget {
  const AdminMainShell({super.key});

  @override
  State<AdminMainShell> createState() => _AdminMainShellState();
}

class _AdminMainShellState extends State<AdminMainShell> {
  final AdminService _adminService = AdminService();

  int _currentIndex = 0;
  bool _isLoading = true;
  String? _errorMessage;
  AdminDashboardData? _dashboardData;

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  Future<void> _refreshData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await _adminService.loadAdminDashboardData();
      if (!mounted) {
        return;
      }

      setState(() {
        _dashboardData = data;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage =
            'Failed to load admin data from Firestore. Pull to retry.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.brandNavy,
      appBar: AppBar(
        backgroundColor: AppColors.brandNavy,
        elevation: 0,
        title: Text(_titleForIndex(_currentIndex)),
        actions: [
          _buildSupportNotificationAction(),
          IconButton(
            onPressed: _refreshData,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh data',
          ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  Widget _buildSupportNotificationAction() {
    final supportChatService = Provider.of<SupportChatService>(
      context,
      listen: false,
    );

    return StreamBuilder<int>(
      stream: supportChatService.watchUnreadAdminNotificationCount(),
      builder: (context, snapshot) {
        final unreadCount = snapshot.data ?? 0;

        return IconButton(
          tooltip: 'Support notifications',
          onPressed: () async {
            final unreadThreads = await supportChatService
                .watchUnreadAdminThreads()
                .first;

            if (!mounted) {
              return;
            }

            if (unreadThreads.length == 1) {
              final thread = unreadThreads.first;
              await supportChatService.markThreadReadForAdmin(thread.threadId);

              if (!mounted) {
                return;
              }

              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AdminSupportChatScreen(thread: thread),
                ),
              );
              return;
            }

            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const AdminSupportNotificationsScreen(),
              ),
            );
          },
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(Icons.notifications_none_rounded),
              if (unreadCount > 0)
                Positioned(
                  right: -6,
                  top: -6,
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 18,
                      minHeight: 18,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.threatRed,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      unreadCount > 99 ? '99+' : unreadCount.toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.trustWhite,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        height: 1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody() {
    if (_currentIndex == 5) {
      return const SafeArea(
        top: false,
        child: AdminSupportThreadsScreen(
          key: PageStorageKey<String>('admin_support_threads'),
        ),
      );
    }

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                color: AppColors.threatRed,
                size: 44,
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.trustWhite,
                  fontSize: 14,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: _refreshData,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final data = _dashboardData;
    if (data == null) {
      return const Center(
        child: Text(
          'No data available.',
          style: TextStyle(color: AppColors.trustWhite),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: IndexedStack(
        index: _currentIndex,
        children: [
          AdminDashboardScreen(
            key: const PageStorageKey<String>('admin_dashboard'),
            data: data,
            onRefresh: _refreshData,
          ),
          AdminUsersScreen(
            key: const PageStorageKey<String>('admin_users'),
            users: data.users,
            onRefresh: _refreshData,
          ),
          AdminSmsScreen(
            key: const PageStorageKey<String>('admin_sms'),
            records: data.smsScans,
            onRefresh: _refreshData,
          ),
          AdminCallsScreen(
            key: const PageStorageKey<String>('admin_calls'),
            records: data.callScans,
            onRefresh: _refreshData,
          ),
          AdminImagesScreen(
            key: const PageStorageKey<String>('admin_images'),
            records: data.imageScans,
            onRefresh: _refreshData,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigation() {
    return BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      backgroundColor: AppColors.brandNavy,
      selectedItemColor: AppColors.brandCyan,
      unselectedItemColor: AppColors.mutedSteel,
      selectedLabelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      unselectedLabelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      currentIndex: _currentIndex,
      onTap: (index) {
        setState(() {
          _currentIndex = index;
        });
      },
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.dashboard_outlined),
          activeIcon: Icon(Icons.dashboard),
          label: 'Dashboard',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.people_outline),
          activeIcon: Icon(Icons.people),
          label: 'Users',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.sms_outlined),
          activeIcon: Icon(Icons.sms),
          label: 'SMS',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.call_outlined),
          activeIcon: Icon(Icons.call),
          label: 'Calls',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.image_outlined),
          activeIcon: Icon(Icons.image),
          label: 'Images',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.support_agent_outlined),
          activeIcon: Icon(Icons.support_agent),
          label: 'Support',
        ),
      ],
    );
  }

  String _titleForIndex(int index) {
    switch (index) {
      case 0:
        return 'Admin Dashboard';
      case 1:
        return 'Admin Users';
      case 2:
        return 'SMS Records';
      case 3:
        return 'Call Records';
      case 4:
        return 'Image Records';
      case 5:
        return 'Support Threads';
      default:
        return 'Admin';
    }
  }
}
