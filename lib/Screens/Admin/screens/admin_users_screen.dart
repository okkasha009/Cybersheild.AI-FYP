import 'package:cybershield_ai/Screens/Admin/widgets/admin_search_field.dart';
import 'package:cybershield_ai/Screens/Admin/widgets/admin_section_header.dart';
import 'package:cybershield_ai/Screens/Admin/widgets/admin_user_card.dart';
import 'package:cybershield_ai/constant/colors/colors.dart';
import 'package:cybershield_ai/data/services/admin_service.dart';
import 'package:flutter/material.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({
    super.key,
    required this.users,
    required this.onRefresh,
  });

  final List<AdminUserRecord> users;
  final Future<void> Function() onRefresh;

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredUsers = _filteredUsers(widget.users, _query);

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          const AdminSectionHeader(
            title: 'Users',
            subtitle: 'All users from the Firestore users collection.',
          ),
          const SizedBox(height: 12),
          AdminSearchField(
            hintText: 'Search by name, email, or uid',
            controller: _searchController,
            onChanged: (value) {
              setState(() {
                _query = value.trim().toLowerCase();
              });
            },
          ),
          const SizedBox(height: 10),
          Text(
            'Showing ${filteredUsers.length} of ${widget.users.length} users',
            style: TextStyle(
              color: AppColors.trustWhite.withOpacity(0.78),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),
          if (filteredUsers.isEmpty)
            _buildEmptyState()
          else
            ...filteredUsers.map((user) => AdminUserCard(user: user)),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
      ),
      child: const Text(
        'No users match your search.',
        style: TextStyle(color: AppColors.mutedSteel, fontSize: 13),
      ),
    );
  }

  List<AdminUserRecord> _filteredUsers(
    List<AdminUserRecord> users,
    String query,
  ) {
    if (query.isEmpty) {
      return users;
    }

    return users.where((user) {
      return user.displayName.toLowerCase().contains(query) ||
          user.email.toLowerCase().contains(query) ||
          user.userId.toLowerCase().contains(query);
    }).toList(growable: false);
  }
}
