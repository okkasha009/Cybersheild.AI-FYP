import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cybershield_ai/constant/colors/colors.dart';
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
  final _companyController = TextEditingController();
  final _roleController = TextEditingController();
  final _focusController = TextEditingController();
  final _emailController = TextEditingController();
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
    _companyController.dispose();
    _roleController.dispose();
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
      _companyController.text = (data['organization'] as String?) ?? '';
      _roleController.text = (data['role'] as String?) ?? '';
      _focusController.text = (data['protectionFocus'] as String?) ?? '';
      _emailController.text =
          (data['email'] as String?) ?? authUser?.email ?? '';
    } else {
      _fullNameController.text = authUser?.displayName ?? '';
      _emailController.text = authUser?.email ?? '';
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
                  hint: '+1 555 123 4567',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 12),
                _buildInputField(
                  controller: _companyController,
                  label: 'Organization',
                  hint: 'Company name',
                  icon: Icons.business_outlined,
                ),
                const SizedBox(height: 12),
                _buildInputField(
                  controller: _roleController,
                  label: 'Role',
                  hint: 'e.g. Security Analyst',
                  icon: Icons.badge_outlined,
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

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      final fullName = _fullNameController.text.trim();
      final email = _emailController.text.trim();

      // Update Firestore
      await FirebaseFirestore.instance.collection('users').doc(widget.uid).set({
        'fullName': fullName,
        'email': email,
        'phone': _phoneController.text.trim(),
        'organization': _companyController.text.trim(),
        'role': _roleController.text.trim(),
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
