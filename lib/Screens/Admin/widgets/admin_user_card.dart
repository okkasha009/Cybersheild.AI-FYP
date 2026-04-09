import 'package:cybershield_ai/constant/colors/colors.dart';
import 'package:cybershield_ai/data/services/admin_service.dart';
import 'package:flutter/material.dart';

class AdminUserCard extends StatelessWidget {
  const AdminUserCard({
    super.key,
    required this.user,
  });

  final AdminUserRecord user;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.brandCyan.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person_outline,
                  color: AppColors.brandCyan,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  user.displayName.isEmpty ? '(No name)' : user.displayName,
                  style: const TextStyle(
                    color: AppColors.trustWhite,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _metadataLine('Email', user.email.isEmpty ? '-' : user.email),
          const SizedBox(height: 6),
          _metadataLine('UID', user.userId),
        ],
      ),
    );
  }

  Widget _metadataLine(String label, String value) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(
          color: AppColors.trustWhite,
          fontSize: 12,
          height: 1.35,
        ),
        children: [
          TextSpan(
            text: '$label: ',
            style: TextStyle(
              color: AppColors.trustWhite.withOpacity(0.72),
              fontWeight: FontWeight.w600,
            ),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
      softWrap: true,
    );
  }
}
