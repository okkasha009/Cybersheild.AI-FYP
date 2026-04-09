import 'package:cybershield_ai/Screens/Admin/screens/admin_support_chat_screen.dart';
import 'package:cybershield_ai/Screens/Admin/widgets/admin_search_field.dart';
import 'package:cybershield_ai/Screens/Admin/widgets/admin_section_header.dart';
import 'package:cybershield_ai/Screens/Admin/widgets/support_thread_tile.dart';
import 'package:cybershield_ai/constant/colors/colors.dart';
import 'package:cybershield_ai/data/models/support_thread_model.dart';
import 'package:cybershield_ai/data/services/support_chat_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AdminSupportThreadsScreen extends StatefulWidget {
  const AdminSupportThreadsScreen({super.key});

  @override
  State<AdminSupportThreadsScreen> createState() =>
      _AdminSupportThreadsScreenState();
}

class _AdminSupportThreadsScreenState extends State<AdminSupportThreadsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final supportChatService = Provider.of<SupportChatService>(
      context,
      listen: false,
    );

    return StreamBuilder<List<SupportThreadModel>>(
      stream: supportChatService.watchAdminThreads(),
      builder: (context, snapshot) {
        final allThreads = snapshot.data ?? const <SupportThreadModel>[];
        final filteredThreads = _filteredThreads(allThreads, _query);

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            children: [
              const AdminSectionHeader(
                title: 'Support Threads',
                subtitle: 'Real-time user support conversations from Firestore.',
              ),
              const SizedBox(height: 12),
              AdminSearchField(
                hintText: 'Search by user name, email, or message',
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    _query = value.trim().toLowerCase();
                  });
                },
              ),
              const SizedBox(height: 10),
              Text(
                'Showing ${filteredThreads.length} of ${allThreads.length} threads',
                style: TextStyle(
                  color: AppColors.trustWhite.withOpacity(0.78),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 10),
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData)
                _buildLoadingPanel()
              else if (snapshot.hasError)
                _buildErrorPanel()
              else if (filteredThreads.isEmpty)
                _buildEmptyPanel()
              else
                ...filteredThreads.map(
                  (thread) => SupportThreadTile(
                    thread: thread,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AdminSupportChatScreen(thread: thread),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  List<SupportThreadModel> _filteredThreads(
    List<SupportThreadModel> threads,
    String query,
  ) {
    if (query.isEmpty) {
      return threads;
    }

    return threads.where((thread) {
      return thread.userName.toLowerCase().contains(query) ||
          thread.userEmail.toLowerCase().contains(query) ||
          thread.userId.toLowerCase().contains(query) ||
          thread.lastMessage.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  Widget _buildLoadingPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
      ),
      child: const Row(
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.brandCyan,
            ),
          ),
          SizedBox(width: 10),
          Text(
            'Loading support threads...',
            style: TextStyle(
              color: AppColors.mutedSteel,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
      ),
      child: const Text(
        'Could not load support threads. Pull to retry.',
        style: TextStyle(
          color: AppColors.threatRed,
          fontSize: 13,
          height: 1.3,
        ),
      ),
    );
  }

  Widget _buildEmptyPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
      ),
      child: const Text(
        'No support conversations yet.',
        style: TextStyle(
          color: AppColors.mutedSteel,
          fontSize: 13,
        ),
      ),
    );
  }
}
