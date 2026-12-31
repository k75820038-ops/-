import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:library_app/providers/locale_provider.dart';
import 'package:library_app/repositories/api_auth_repository.dart';
import 'package:library_app/theme/app_colors.dart';
import 'package:library_app/widgets/default_text.dart';

class ResetPasswordScreen extends StatefulWidget {
  final LocaleProvider localeProvider;
  final String phone, code;
  const ResetPasswordScreen({
    super.key,
    required this.localeProvider,
    required this.phone,
    required this.code,
  });

  @override
  State<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final formKey = GlobalKey<FormState>();

  final passwordController = TextEditingController();
  final confirmController = TextEditingController();

  // Language
  bool get isArabic => widget.localeProvider.isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  @override
  void dispose() {
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  Future<void> resetPassword() async {
    if (!formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);

    try {
      await ApiAuthRepository()
          .reset(widget.phone, widget.code, passwordController.text);
    } on DioException catch (e) {
      final data = e.response?.data;
      messenger.showSnackBar(SnackBar(
        content: Text(data is Map
            ? '${data['message']}'
            : _t('Cannot reach the server', 'ما قدرنا نوصل للسيرفر')),
      ));
      return;
    }
    if (!mounted) return;

    messenger.showSnackBar(SnackBar(
      content: Text(_t('Password changed!', 'تم تغيير كلمة المرور!')),
    ));
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/library_back.png',
            fit: BoxFit.cover,
          ),

          Container(
            color: Colors.black.withValues(alpha: 0.55),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Container(
                  constraints: const BoxConstraints(
                    maxWidth: 420,
                  ),
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: AppColors.divider,
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 25,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),

                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/images/kfl.png',
                          height: 150,
                        ),

                        const SizedBox(height: 18),

                        Text(
                          _t(
                            'Create a New Password',
                            'أنشئ كلمة مرور جديدة',
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),

                        const SizedBox(height: 12),

                        Text(
                          _t(
                            'One last step. Choose a new password '
                                'for your account.',
                            'خطوة أخيرة. اختر كلمة مرور جديدة '
                                'لحسابك.',
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.6,
                            color: AppColors.greyText,
                          ),
                        ),

                        const SizedBox(height: 30),

                        DefaultText(
                          controller: passwordController,
                          hin: _t(
                            'Enter your new password',
                            'أدخل كلمة المرور الجديدة',
                          ),
                          lab: _t(
                            'New Password',
                            'كلمة المرور الجديدة',
                          ),
                          preicon: Icons.lock_outline,
                          ispassw: true,
                          function: (value) {
                            if (value == null || value.isEmpty) {
                              return _t(
                                'Please enter a password',
                                'يرجى إدخال كلمة المرور',
                              );
                            }

                            if (value.length < 8) {
                              return _t(
                                'Password must be at least 8 characters',
                                'يجب أن تتكون كلمة المرور من 8 أحرف على الأقل',
                              );
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 18),

                        DefaultText(
                          controller: confirmController,
                          hin: _t(
                            'Confirm your new password',
                            'أكد كلمة المرور الجديدة',
                          ),
                          lab: _t(
                            'Confirm Password',
                            'تأكيد كلمة المرور',
                          ),
                          preicon: Icons.lock_reset,
                          ispassw: true,
                          function: (value) {
                            if (value == null || value.isEmpty) {
                              return _t(
                                'Please confirm your password',
                                'يرجى تأكيد كلمة المرور',
                              );
                            }

                            if (value != passwordController.text) {
                              return _t(
                                'Passwords do not match',
                                'كلمتا المرور غير متطابقتين',
                              );
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 28),

                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: resetPassword,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.white,
                              elevation: 4,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              _t(
                                'RESET PASSWORD',
                                'تغيير كلمة المرور',
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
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