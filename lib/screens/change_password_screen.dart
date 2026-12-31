import 'package:flutter/material.dart';

import '../repositories/profile_repository.dart';
import '../theme/app_colors.dart';

class ChangePasswordScreen extends StatefulWidget {
  final ProfileRepository profileRepository;

  const ChangePasswordScreen({super.key, required this.profileRepository});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();

  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isSaving = false;
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  String _tr(String english, String arabic) {
    return _isArabic ? arabic : english;
  }

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String _translateError(String error) {
    final message = error.replaceFirst('Exception: ', '');

    if (!_isArabic) return message;

    switch (message) {
      case 'Current password is incorrect':
        return 'كلمة المرور الحالية غير صحيحة';
      case 'New password must be at least 6 characters':
        return 'يجب أن تتكون كلمة المرور الجديدة من 6 أحرف على الأقل';
      default:
        return message;
    }
  }

  Future<void> _changePassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      await widget.profileRepository.changePassword(
        currentPassword: _currentPasswordController.text,
        newPassword: _newPasswordController.text,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _tr('Password changed successfully', 'تم تغيير كلمة المرور بنجاح'),
          ),
        ),
      );

      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_translateError(error.toString()))),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Widget _buildPasswordField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required bool obscureText,
    required VoidCallback onVisibilityPressed,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          obscureText: obscureText,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: const Icon(
              Icons.lock_outline,
              color: AppColors.lightBrown,
            ),
            suffixIcon: IconButton(
              onPressed: onVisibilityPressed,
              icon: Icon(
                obscureText
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: AppColors.greyText,
              ),
            ),
            filled: true,
            fillColor: AppColors.card,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.divider),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.divider),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.secondary,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _tr('Change Password', 'تغيير كلمة المرور'),
          style: const TextStyle(
            color: AppColors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        backgroundColor: AppColors.lightBrown,
        iconTheme: const IconThemeData(color: AppColors.white),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 15),

              _buildPasswordField(
                label: _tr('Current Password', 'كلمة المرور الحالية'),
                hint: _tr('Enter current password', 'أدخل كلمة المرور الحالية'),
                controller: _currentPasswordController,
                obscureText: _obscureCurrent,
                onVisibilityPressed: () {
                  setState(() {
                    _obscureCurrent = !_obscureCurrent;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return _tr(
                      'Please enter current password',
                      'يرجى إدخال كلمة المرور الحالية',
                    );
                  }
                  return null;
                },
              ),

              const SizedBox(height: 22),

              _buildPasswordField(
                label: _tr('New Password', 'كلمة المرور الجديدة'),
                hint: _tr('Enter new password', 'أدخل كلمة المرور الجديدة'),
                controller: _newPasswordController,
                obscureText: _obscureNew,
                onVisibilityPressed: () {
                  setState(() {
                    _obscureNew = !_obscureNew;
                  });
                },
                validator: (value) {
                  if (value == null || value.length < 6) {
                    return _tr(
                      'Password must be at least 6 characters',
                      'يجب أن تتكون كلمة المرور من 6 أحرف على الأقل',
                    );
                  }
                  return null;
                },
              ),

              const SizedBox(height: 22),

              _buildPasswordField(
                label: _tr('Confirm New Password', 'تأكيد كلمة المرور الجديدة'),
                hint: _tr(
                  'Re-enter new password',
                  'أعد إدخال كلمة المرور الجديدة',
                ),
                controller: _confirmPasswordController,
                obscureText: _obscureConfirm,
                onVisibilityPressed: () {
                  setState(() {
                    _obscureConfirm = !_obscureConfirm;
                  });
                },
                validator: (value) {
                  if (value != _newPasswordController.text) {
                    return _tr(
                      'Passwords do not match',
                      'كلمتا المرور غير متطابقتين',
                    );
                  }
                  return null;
                },
              ),

              const SizedBox(height: 35),

              ElevatedButton(
                onPressed: _isSaving ? null : _changePassword,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.white,
                        ),
                      )
                    : Text(
                        _tr('Save Password', 'حفظ كلمة المرور'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
