import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:library_app/printer/glass.dart';
import 'package:library_app/providers/locale_provider.dart';
import 'package:library_app/repositories/api_auth_repository.dart';
import 'package:library_app/screens/login/reset_password_screen.dart';
import 'package:library_app/theme/app_colors.dart';

class OtpVerificationScreen extends StatefulWidget {
  final LocaleProvider localeProvider;
  final String phone;

  const OtpVerificationScreen({
    super.key,
    required this.localeProvider,
    required this.phone
  });

  @override
  State<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState
    extends State<OtpVerificationScreen>
    with SingleTickerProviderStateMixin {

  // Language
  bool get isArabic => widget.localeProvider.isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  // OTP fields
  final List<TextEditingController> controllers =
  List.generate(6, (_) => TextEditingController());

  final List<FocusNode> focusNodes =
  List.generate(6, (_) => FocusNode());

  // Glowing animation
  late AnimationController glowController;

  bool isMerged = false;
  bool isWrong = false;
  bool isSuccess = false;
  bool isChecking = false;
  var valid = false;
  @override
  void initState() {
    super.initState();

    glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    for (final controller in controllers) {
      controller.dispose();
    }

    for (final node in focusNodes) {
      node.dispose();
    }

    glowController.dispose();

    super.dispose();
  }

  // Move between OTP fields
  void onCodeChanged(String value, int index) {
    if (isChecking) return;

    if (value.isNotEmpty) {
      if (index < 5) {
        focusNodes[index + 1].requestFocus();
      } else {
        FocusScope.of(context).unfocus();
        verifyCode();
      }
    } else {
      if (index > 0) {
        focusNodes[index - 1].requestFocus();
      }
    }
  }

  // Verify code
  Future<void> verifyCode() async {
    final code = controllers.map((c) => c.text).join();

    if (code.length != 6 || isChecking) return;

    setState(() {
      isChecking = true;
      isMerged = true;
      isWrong = false;
    });

    await Future.delayed(
      const Duration(milliseconds: 850),
    );

    if (!mounted) return;

    try {
      await ApiAuthRepository().verifyCode(widget.phone, code);
      valid = true;
    } catch (_) {}
    if (!mounted) return;

    if (valid) {
      setState(() {
        isSuccess = true;
      });

      await Future.delayed(
        const Duration(milliseconds: 900),
      );

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ResetPasswordScreen(
            phone: widget.phone,
            code: code,
            localeProvider: widget.localeProvider,
          ),
        ),
      );
    } else {
      setState(() {
        isWrong = true;
      });

      await Future.delayed(
        const Duration(milliseconds: 1300),
      );

      if (!mounted) return;

      for (final controller in controllers) {
        controller.clear();
      }

      setState(() {
        isMerged = false;
        isWrong = false;
        isSuccess = false;
        isChecking = false;
      });

      focusNodes[0].requestFocus();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _t(
              'Incorrect verification code!',
              'رمز التحقق غير صحيح!',
            ),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // OTP box with rotating glowing border
  Widget buildOtpBox(int index) {
    return AnimatedBuilder(
      animation: glowController,
      builder: (context, child) {
        return Container(
          height: 62,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: SweepGradient(
              transform: GradientRotation(
                glowController.value * 2 * 3.1415926535,
              ),
              colors: const [
                Color(0xFF4A2C1D),
                Color(0xFF220A00),
                Color(0xFFFFA000),
                Color(0xFFFFE2A3),
                Color(0xFFC5A46D),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFC5A46D).withOpacity(0.35),
                blurRadius: 9,
                spreadRadius: 1,
              ),
            ],
          ),
          padding: const EdgeInsets.all(2),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextField(
              controller: controllers[index],
              focusNode: focusNodes[index],
              enabled: !isChecking,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              maxLength: 1,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
              ],
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.darkText,
              ),
              decoration: const InputDecoration(
                counterText: '',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (value) {
                onCodeChanged(value, index);
              },
            ),
          ),
        );
      },
    );
  }

  // Merged card
  Widget buildMergedCard() {
    return Container(
      width: 65,
      height: 65,
      decoration: BoxDecoration(
        color: isSuccess
            ? const Color(0xFFE5F2E3)
            : AppColors.card,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: isSuccess
              ? Colors.green
              : const Color(0xFFC5A46D),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: isSuccess
                ? Colors.green.withOpacity(0.3)
                : const Color(0xFFC5A46D).withOpacity(0.4),
            blurRadius: 15,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Center(
        child: isSuccess
            ? const Icon(
          Icons.check_circle_outline,
          color: Colors.green,
          size: 50,
        )
            : Text(
          controllers.map((c) => c.text).join(),
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.bold,
            letterSpacing: 8,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }

  // Resend code
  void resendCode() {
    if (isChecking) return;

    for (final controller in controllers) {
      controller.clear();
    }

    setState(() {
      isMerged = false;
      isWrong = false;
      isSuccess = false;
    });

    focusNodes[0].requestFocus();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _t(
            'Resend will be connected later.',
            'إعادة إرسال الرمز ستتم إضافتها لاحقاً.',
          ),
        ),
      ),
    );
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
            color: Colors.black.withOpacity(0.55),
          ),

          // Main content
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(
                    maxWidth: 420,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 35,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(
                      color: const Color(0xFFC5A46D),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 25,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.mark_email_read_outlined,
                        size: 42,
                        color: AppColors.secondary,
                      ),

                      const SizedBox(height: 18),

                      Text(
                        _t(
                          'Verify your Account',
                          'تحقق من حسابك',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),

                      const SizedBox(height: 12),

                      Text(
                        _t(
                          'We sent a 6-digit code to your Telegram.',
                          'أرسلنا رمزاً مكوناً من 6 أرقام إلى حسابك على تيليغرام.',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.greyText,
                          height: 1.5,
                        ),
                      ),

                      const SizedBox(height: 30),

                      // OTP boxes or merged card
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 500),
                        switchInCurve: Curves.easeOutBack,
                        switchOutCurve: Curves.easeIn,
                        transitionBuilder: (child, animation) {
                          return ScaleTransition(
                            scale: animation,
                            child: FadeTransition(
                              opacity: animation,
                              child: child,
                            ),
                          );
                        },
                        child: isMerged
                            ? isWrong
                            ? const SizedBox(
                          key: ValueKey('shattering'),
                          width: 220,
                          height: 65,
                        )
                            : buildMergedCard()
                            : Row(
                          key: const ValueKey('otp_boxes'),
                          mainAxisAlignment:
                          MainAxisAlignment.center,
                          children: List.generate(
                            6,
                                (index) => Expanded(
                              child: Padding(
                                padding:
                                const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                child: buildOtpBox(index),
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 28),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              _t(
                                "Didn't receive the code?",
                                'لم يصلك الرمز؟',
                              ),
                              style: const TextStyle(
                                color: AppColors.greyText,
                                fontSize: 12,
                              ),
                            ),
                          ),

                          TextButton(
                            onPressed: resendCode,
                            child: Text(
                              _t(
                                'Resend code',
                                'إعادة إرسال الرمز',
                              ),
                              style: const TextStyle(
                                color: AppColors.secondary,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Full-screen falling glass shards
          if (isWrong)
            Positioned.fill(
              child: IgnorePointer(
                child: TweenAnimationBuilder<double>(
                  key: const ValueKey('falling_shards'),
                  tween: Tween<double>(
                    begin: 0,
                    end: 1,
                  ),
                  duration: const Duration(milliseconds: 1300),
                  builder: (context, progress, child) {
                    return CustomPaint(
                      painter: GlassShatterPainter(
                        progress: progress,
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}