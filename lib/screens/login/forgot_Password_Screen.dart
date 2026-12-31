import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:library_app/providers/locale_provider.dart';
import 'package:library_app/repositories/api_auth_repository.dart';
import 'package:library_app/screens/login/verification_screen.dart';
import 'package:library_app/theme/app_colors.dart';
import 'package:library_app/widgets/default_text.dart';

class ForgotPassword extends StatefulWidget {
  final LocaleProvider localeProvider;

  const ForgotPassword({
    super.key,
    required this.localeProvider,
  });

  @override
  State<ForgotPassword> createState() => _ForgotPasswordState();
}

class _ForgotPasswordState extends State<ForgotPassword> {
  final TextEditingController emailController = TextEditingController();

  final GlobalKey<FormState> formkey = GlobalKey<FormState>();

  // Language
  bool get isArabic => widget.localeProvider.isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background
          Image.asset(
            'assets/images/library_back.png',
            fit: BoxFit.cover,
          ),

          // Dark overlay
          Container(
            color: Colors.black.withOpacity(0.45),
          ),

          // Content
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: Container(
                  constraints: const BoxConstraints(
                    maxWidth: 430,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 25,
                    vertical: 35,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: const Color(0xFFC5A46D),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 25,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),

                  child: Form(
                    key: formkey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Title
                        Text(
                          _t('Lost your pen?', 'أضعت قلمك؟'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Description
                        Text(
                          _t(
                            'Every story has a way back. '
                                'Enter your phone number and we will help '
                                'you find yours.',
                            'لكل حكاية طريق للعودة. '
                                'أدخل رقمك وسنساعدك '
                                'في العثور على طريقك.',
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.6,
                            color: AppColors.greyText,
                          ),
                        ),

                        const SizedBox(height: 32),

                        // Phone field
                        DefaultText(
                          controller: emailController,
                          function: (value) {
                            final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
                            if (digits.length < 8 || digits.length > 15) {
                              return _t('Please enter a valid phone number', 'يرجى إدخال رقم صحيح');
                            }
                            return null;
                          },
                          kebotype: TextInputType.phone,
                          tsy: const TextStyle(color: AppColors.darkText),
                          hin: _t('Enter your phone number', 'أدخل رقم هاتفك'),
                          lab: _t('Phone Number', 'رقم الهاتف'),
                          preicon: Icons.phone_outlined,
                        ),

                        const SizedBox(height: 25),

                        // Send button
                        SizedBox(
                          width: double.infinity,
                          height: 55,
                          child: ElevatedButton(
                            onPressed: () async {
                        if (!formkey.currentState!.validate()) return;
                        final phone = emailController.text.trim();

                        try {
                        await ApiAuthRepository().forgot(phone);
                        } on DioException catch (e) {
                        if (!context.mounted) return;
                        final data = e.response?.data;
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(data is Map
                        ? '${data['message']}\n${data['bot_link'] ?? ''}'
                            : _t('Cannot reach the server', 'ما قدرنا نوصل للسيرفر')),
                        ));
                        return;
                        }
                        if (!context.mounted) return;

                        Navigator.push(
                        context,
                        MaterialPageRoute(
                        builder: (_) => OtpVerificationScreen(
                        localeProvider: widget.localeProvider,
                        phone: phone,
                        ),
                        ),
                        );
                        },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.secondary,
                              foregroundColor: AppColors.white,
                              elevation: 5,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              _t(
                                'SEND RESET LINK',
                                'إرسال رابط الاستعادة',
                              ),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),

                        // Back to login
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          child: Text(
                            _t(
                              'Back to login',
                              'العودة إلى تسجيل الدخول',
                            ),
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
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