import 'package:flutter/material.dart';
import 'package:library_app/providers/locale_provider.dart';
import 'package:library_app/providers/notification_provider.dart';
import 'package:library_app/screens/home_screen.dart';
import 'package:library_app/screens/login/forgot_Password_Screen.dart';
import 'package:library_app/screens/login/register_Screen.dart';
import 'package:library_app/services/api_client.dart';
import 'package:library_app/theme/app_colors.dart';
import 'package:library_app/widgets/default_text.dart';
import 'package:dio/dio.dart';
import 'package:library_app/admin/library_home.dart';
import 'package:library_app/employee/employee_home.dart';
import 'package:library_app/repositories/api_auth_repository.dart';
import 'package:library_app/widgets/notification_bell.dart';

class LoginScreen extends StatefulWidget {
  final LocaleProvider localeProvider;
  final NotificationProvider notificationProvider;
  const LoginScreen({
    super.key,
    required this.localeProvider,
    required this.notificationProvider,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool obscurePassword = true;

  // Language
  bool get isArabic => widget.localeProvider.isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }
  bool isLoading = false;

  Future<void> login() async {
    final localeProvider = widget.localeProvider;
    final notificationProvider = widget.notificationProvider;
    void toggle() => localeProvider.changeLanguage(
      localeProvider.isArabic ? 'en' : 'ar',
    );

    setState(() => isLoading = true);

    try {
      final role = await ApiAuthRepository().login(
        emailController.text.trim(),
        passwordController.text,
      );
      if (!mounted) return;//حطيناها لنعرف اذا الشاشة اسعتها موجودة او لا

      Future<void> logout(BuildContext pageContext) async {
        final navigator = Navigator.of(pageContext);
        try {
          await ApiClient.instance.post('/auth/logout');
        }
        catch (_) {}
        ApiClient.instance.clearAuthToken();

        navigator.pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => LoginScreen(
              localeProvider: localeProvider,
              notificationProvider: notificationProvider,
            ),
          ),
              (_) => false,
        );
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (pageContext) => switch (role) {
            'owner' => LibraryHome(
              onToggleLanguage: toggle,
              onLogout: () => logout(pageContext),
              bell: NotificationBell(
                localeProvider: localeProvider,
                notificationProvider: notificationProvider,
              ),
            ),
            'employee' => EmployeeHome(
              onToggleLanguage: toggle,
              onLogout: () => logout(pageContext),
              bell: NotificationBell(
                localeProvider: localeProvider,
                notificationProvider: notificationProvider,
              ),
            ),
             _ => HomeScreen(
              localeProvider: localeProvider,
              notificationProvider: notificationProvider,
            ),
          },
        ),
      );
    }

    on DioException catch (e) {
      if (!mounted) return;
      final data = e.response?.data;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            data is Map && data['message'] != null
                ? data['message'].toString()
                : _t('Cannot reach the server', 'ما قدرنا نوصل للسيرفر'),
          ),
        ),
      );
    }
    finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
            color: AppColors.primary.withOpacity(0.35),
          ),

          SafeArea(
            child: Stack(
              children:[
                Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.menu_book_rounded,
                          size: 65,
                          color: AppColors.beige,
                        ),

                        const SizedBox(height: 12),

                        Text(
                          'Library',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: AppColors.card,
                            fontSize: 28,
                          ),
                          textAlign: TextAlign.center,
                        ),

                        const SizedBox(height: 8),

                        Text(
                          _t(
                            'Between nights of writing and reading, I learned to listen.',
                            'بين ليالٍ من الكتابة والقراءة، تعلمت أن أُصغي.',
                          ),
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: AppColors.beige,
                          ),
                          textAlign: TextAlign.center,
                        ),

                        const SizedBox(height: 28),

                        _buildLoginCard(theme),
                      ],
                    ),
                  ),
                ),
              ),
                Positioned(
                  top: 12,
                  left: 20,
                  child: TextButton(
                    onPressed: () {
                      widget.localeProvider.changeLanguage(
                        isArabic ? 'en' : 'ar',
                      );
                    },
                    style: TextButton.styleFrom(
                      backgroundColor: AppColors.card,
                      foregroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: Text(
                      isArabic ? 'العربية' : 'English',
                    ),
                  ),
                ),
              ]
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.card.withOpacity(0.96),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: AppColors.beige,
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          Text(
            _t('Your story', 'حكايتك'),
            style: theme.textTheme.headlineSmall?.copyWith(
              color: AppColors.primary,
              fontSize: 30,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            _t(
              'Log in so we can continue the plot.',
              'سجّل دخولك لنتابع الحكاية.',
            ),
            style: theme.textTheme.bodyLarge?.copyWith(
              color: AppColors.lightBrown,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 28),

          DefaultText(
            controller: emailController,
            hin: _t(
              'Enter your membership name',
              'أدخل اسم العضوية',
            ),
            lab: _t('Member', 'العضوية'),
            preicon: Icons.person,
            kebotype: TextInputType.text,
          ),

          const SizedBox(height: 18),

          DefaultText(
            controller: passwordController,
            hin: _t(
              'Enter your password',
              'أدخل كلمة المرور',
            ),
            lab: _t('Password', 'كلمة المرور'),
            preicon: Icons.lock,
            ispassw: true,
            kebotype: TextInputType.text,
          ),

          const SizedBox(height: 12),

          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ForgotPassword(
                      localeProvider: widget.localeProvider,
                    ),
                  ),
                );
              },
              child: Text(
                _t('Forgot your pen?', 'هل فقدت قلمك؟'),
                style: const TextStyle(
                  color: AppColors.secondary,
                  decoration: TextDecoration.underline,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isLoading ? null : login,
              child: Text(
                _t('LOGIN', 'تسجيل الدخول'),
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          const SizedBox(height: 8),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  _t(
                    "Don't have an account?",
                    'ليس لديك حساب؟',
                  ),
                ),
              ),

              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RegisterScreen(
                        localeProvider: widget.localeProvider,
                      ),
                    ),
                  );
                },
                child: Text(
                  _t('Create A Story?', 'ابدأ حكايتك؟'),
                  style: const TextStyle(
                    color: AppColors.secondary,
                    decoration: TextDecoration.underline,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}