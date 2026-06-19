import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cybershield_ai/constant/colors/colors.dart';
import 'package:cybershield_ai/core/constants/profile_form_options.dart';
import 'package:cybershield_ai/core/utils/auth_validators.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class EditProfileScreen extends StatefulWidget {
  final String uid;
  const EditProfileScreen({super.key, required this.uid});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _fullNameController;
  final _phoneController = TextEditingController();
  final _focusController = TextEditingController();
  final _emailController = TextEditingController();
  String? _selectedOrganization;
  String? _selectedRole;
  List<String> _organizationOptions = ProfileFormOptions.organizationOptions;
  List<String> _roleOptions = ProfileFormOptions.roleOptions;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fullNameController = TextEditingController();
    _loadUser();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _focusController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _loadUser() async {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.uid)
        .get();
    final authUser = FirebaseAuth.instance.currentUser;
    if (doc.exists) {
      final data = doc.data()!;
      _fullNameController.text =
          (data['fullName'] as String?) ?? authUser?.displayName ?? '';
      _phoneController.text = (data['phone'] as String?) ?? '';
      final organization = (data['organization'] as String?) ?? '';
      final role = (data['role'] as String?) ?? '';

      _selectedOrganization = organization.trim().isEmpty
          ? null
          : organization.trim();
      _selectedRole = role.trim().isEmpty ? null : role.trim();
      _organizationOptions = ProfileFormOptions.organizationOptionsWithCurrent(
        _selectedOrganization,
      );
      _roleOptions = ProfileFormOptions.roleOptionsWithCurrent(_selectedRole);

      _focusController.text = (data['protectionFocus'] as String?) ?? '';
      _emailController.text =
          (data['email'] as String?) ?? authUser?.email ?? '';
    } else {
      _fullNameController.text = authUser?.displayName ?? '';
      _emailController.text = authUser?.email ?? '';
      _organizationOptions = ProfileFormOptions.organizationOptions;
      _roleOptions = ProfileFormOptions.roleOptions;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.brandNavy,
      appBar: AppBar(
        backgroundColor: AppColors.brandNavy,
        elevation: 0,
        title: const Text('Edit Profile'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildInputField(
                  controller: _fullNameController,
                  label: 'Full Name',
                  hint: 'Your full name',
                  icon: Icons.person_outline,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Please enter your name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                _buildInputField(
                  controller: _emailController,
                  label: 'Email',
                  hint: 'you@example.com',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Please enter email';
                    }
                    if (!v.contains('@') || !v.contains('.')) {
                      return 'Enter a valid email';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                _buildInputField(
                  controller: _phoneController,
                  label: 'Phone',
                  hint: '03XXXXXXXXX',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: (value) {
                    return AuthValidators.validatePakistaniPhone(value);
                  },
                ),
                const SizedBox(height: 12),
                _buildDropdownField(
                  value: _selectedOrganization,
                  label: 'Organization',
                  hint: 'Select organization',
                  icon: Icons.business_outlined,
                  options: _organizationOptions,
                  onChanged: (value) {
                    setState(() {
                      _selectedOrganization = value;
                    });
                  },
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please select your organization';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                _buildDropdownField(
                  value: _selectedRole,
                  label: 'Role',
                  hint: 'Select role',
                  icon: Icons.badge_outlined,
                  options: _roleOptions,
                  onChanged: (value) {
                    setState(() {
                      _selectedRole = value;
                    });
                  },
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please select your role';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                _buildInputField(
                  controller: _focusController,
                  label: 'Primary Protection Focus',
                  hint: 'Fraud calls, phishing, deepfakes...',
                  icon: Icons.shield_moon_outlined,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brandCyan,
                      foregroundColor: AppColors.brandNavy,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('Save Changes'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: AppColors.trustWhite,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: validator,
          style: TextStyle(color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: AppColors.mutedSteel),
            filled: true,
            fillColor: Colors.white,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppColors.mutedSteel.withOpacity(0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.brandCyan,
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String? value,
    required String label,
    required String hint,
    required IconData icon,
    required List<String> options,
    required ValueChanged<String?> onChanged,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: AppColors.trustWhite,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: value,
          isExpanded: true,
          onChanged: onChanged,
          validator: validator,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.mutedSteel,
          ),
          style: TextStyle(color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: AppColors.mutedSteel),
            filled: true,
            fillColor: Colors.white,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppColors.mutedSteel.withOpacity(0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.brandCyan,
                width: 2,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.threatRed,
                width: 1.5,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.threatRed,
                width: 2,
              ),
            ),
          ),
          items: options
              .map(
                (option) => DropdownMenuItem<String>(
                  value: option,
                  child: Text(option),
                ),
              )
              .toList(growable: false),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      final fullName = _fullNameController.text.trim();
      final email = _emailController.text.trim();
      final normalizedPhone = AuthValidators.normalizePakistaniPhone(
        _phoneController.text,
      );

      // Update Firestore
      await FirebaseFirestore.instance.collection('users').doc(widget.uid).set({
        'fullName': fullName,
        'email': email,
        'phone': normalizedPhone,
        'organization': (_selectedOrganization ?? '').trim(),
        'role': (_selectedRole ?? '').trim(),
        'protectionFocus': _focusController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Update auth displayName
      if (user != null) {
        if (user.displayName != fullName) {
          await user.updateDisplayName(fullName);
        }
        // Updating Firebase Auth email often requires recent authentication.
        // Persist the new email to Firestore and inform the user to re-login
        // if they want their Auth email updated (reauth flow not implemented here).
        if (user.email != email) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Email updated locally. To change your authentication email, re-login and update from account settings.',
              ),
              backgroundColor: AppColors.warningAmber,
            ),
          );
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Profile updated'),
          backgroundColor: AppColors.safeGreen,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save: ${e.toString()}'),
          backgroundColor: AppColors.threatRed,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}
