import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:library_app/repositories/api_profile_repository.dart';

import '../models/user_profile.dart';
import '../repositories/profile_repository.dart';
import '../theme/app_colors.dart';

class EditProfileScreen extends StatefulWidget {
  final UserProfile profile;
  final ProfileRepository profileRepository;

  const EditProfileScreen({
    super.key,
    required this.profile,
    required this.profileRepository,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;

  bool _isSaving = false;

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  String _tr(String english, String arabic) {
    return _isArabic ? arabic : english;
  }

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(text: widget.profile.fullName);

    _phoneController = TextEditingController(
      text: widget.profile.phoneNumber == 'غير محدد'
          ? ''
          : widget.profile.phoneNumber,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<String?> _ask(String title, {bool secret = false}) {
    var value = '';
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(
          autofocus: true,
          obscureText: secret,
          onChanged: (v) => value = v.trim(),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, value),
            child: Text(_tr('Continue', 'متابعة')),
          ),
        ],
      ),
    );
  }

// بيرجّع false إذا ألغى أو السيرفر رفض
  Future<bool> _changePhone(String phone) async {
    final password = await _ask(_tr('Password', 'كلمة السر'), secret: true);
    if (!mounted || password == null || password.isEmpty) return false;

    final repository = ApiProfileRepository();
    try {
      await repository.requestPhoneChange(phone, password);
      if (!mounted) return false;

      final code = await _ask(_tr('Verification code', 'رمز التحقق'));
      if (code == null || code.isEmpty) return false;

      await repository.confirmPhoneChange(code);
      return true;
    } on DioException catch (e) {
      if (!mounted) return false;
      final data = e.response?.data;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(data is Map
            ? '${data['message']}\n${data['bot_link'] ?? ''}'
            : '${e.message}'),
      ));
      return false;
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final phone = _phoneController.text.trim();
      if (phone != widget.profile.phoneNumber && !await _changePhone(phone)) {
        if (mounted) setState(() => _isSaving = false);
        return;
      }
      final updatedProfile = widget.profile.copyWith(
        fullName: _nameController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
      );

      final result = await widget.profileRepository.updateProfile(
        updatedProfile,
      );

      if (!mounted) return;

      Navigator.pop(context, result);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _tr(
              'Unable to update profile. Please try again.',
              'تعذر تحديث الملف الشخصي. يرجى المحاولة مرة أخرى.',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _tr('Edit Profile', 'تعديل الملف الشخصي'),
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
              const SizedBox(height: 20),

              _buildLabel(_tr('Full Name', 'الاسم الكامل')),
              const SizedBox(height: 8),

              _buildTextField(
                controller: _nameController,
                hint: _tr('Enter your full name', 'أدخل اسمك الكامل'),
                icon: Icons.person_outline,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return _tr('Please enter your name', 'يرجى إدخال الاسم');
                  }
                  return null;
                },
              ),

              const SizedBox(height: 22),

              _buildLabel(_tr('Phone Number', 'رقم الهاتف')),
              const SizedBox(height: 8),

              _buildTextField(
                controller: _phoneController,
                hint: _tr('Enter your phone number', 'أدخل رقم هاتفك'),
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return _tr(
                      'Please enter your phone number',
                      'يرجى إدخال رقم الهاتف',
                    );
                  }

                  if (value.trim().length < 7) {
                    return _tr(
                      'Please enter a valid phone number',
                      'يرجى إدخال رقم هاتف صحيح',
                    );
                  }

                  return null;
                },
              ),

              const SizedBox(height: 35),

              ElevatedButton(
                onPressed: _isSaving ? null : _saveProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  disabledBackgroundColor: AppColors.greyText,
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
                        _tr('Save Changes', 'حفظ التغييرات'),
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

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.primary,
        fontSize: 15,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: AppColors.lightBrown),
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
          borderSide: const BorderSide(color: AppColors.secondary, width: 1.5),
        ),
      ),
    );
  }
}
