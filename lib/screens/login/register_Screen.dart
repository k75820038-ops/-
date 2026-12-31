import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:library_app/providers/locale_provider.dart';
import 'package:library_app/screens/login/location_picker_screen.dart';
import 'package:library_app/screens/login/register_otp_screen.dart';
import 'package:library_app/theme/app_colors.dart';
import 'package:library_app/widgets/default_text.dart';
import 'package:dio/dio.dart';
import 'package:library_app/repositories/api_auth_repository.dart';

class RegisterScreen extends StatefulWidget {
  final LocaleProvider localeProvider;
   const RegisterScreen({
    super.key,
    required this.localeProvider,

  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final formKey = GlobalKey<FormState>();
  final addressController = TextEditingController();
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final ageController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  LatLng? selectedLocation;

  bool get isArabic => widget.localeProvider.isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    ageController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  // Open location picker
  Future<void> chooseLocation() async {
    final result = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (context) => LocationPickerScreen(
          localeProvider: widget.localeProvider,
        ),
      ),
    );

    if (result != null) {
      setState(() {
        selectedLocation = result;
      });
    }
  }

  void showError(DioException e) {
    final data = e.response?.data;
    var message = _t('Cannot reach the server', 'ما قدرنا نوصل للسيرفر');
    if (data is Map) {
      message = '${data['message']}';
      if (data['bot_link'] != null) message += '\n${data['bot_link']}';
    }
    showDialog(
      context: context,
      builder: (_) => AlertDialog(content: SelectableText(message)),
    );
  }

  Future<void> register() async {
    if (!formKey.currentState!.validate()) return;
    if (selectedLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_t('Please choose your location', 'يرجى اختيار موقعك')),
      ));
      return;
    }

    final api = ApiAuthRepository();
    final phone = phoneController.text.trim();
    final password = passwordController.text;

    try {
      await api.register({
        'name': nameController.text.trim(),
        'phone': phone,
        'password': password,
        'password_confirmation': confirmPasswordController.text,
        'age': int.tryParse(ageController.text.trim()),
        'address': addressController.text.trim(),
        'latitude': selectedLocation!.latitude,
        'longitude': selectedLocation!.longitude,
      });
    } on DioException catch (e) {
      if (mounted) showError(e);
      return;
    }
    if (!mounted) return;

    final verified = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RegisterOtpScreen(
          localeProvider: widget.localeProvider,
          onVerify: (code) async {
            try {
              await api.verify(phone, code, password);
              return true;
            } on DioException {
              return false;
            }
          },
        ),
      ),
    );

    if (!mounted || verified != true) return;
    Navigator.pop(context); // رجوع لشاشة الدخول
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

          Container(
            color: Colors.black.withOpacity(0.35),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: Container(
                  width: 500,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.card.withOpacity(0.97),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),

                  child: Form(
                    key: formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Logo
                        const Icon(
                          Icons.menu_book_rounded,
                          size: 48,
                          color: AppColors.primary,
                        ),

                        const SizedBox(height: 12),

                        // Title
                        Text(
                          _t('Create A Story', 'اكتب حكايتك'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),

                        const SizedBox(height: 6),

                        Text(
                          _t(
                            'When silence finds its voice, history writes itself anew.',
                            'حين يجد الصمت صوته، تُكتب الحكايات من جديد.',
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.greyText,
                            fontSize: 13,
                          ),
                        ),

                        const SizedBox(height: 28),

                        // Full Name
                        DefaultText(
                          controller: nameController,
                          hin: _t(
                            'Enter your full name',
                            'أدخل اسمك الكامل',
                          ),
                          lab: _t('Full Name', 'الاسم الكامل'),
                          preicon: Icons.person_outline,
                          function: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return _t(
                                'Please enter your name',
                                'يرجى إدخال اسمك',
                              );
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 16),

                        // Phone Number
                        DefaultText(
                          controller: phoneController,
                          kebotype: TextInputType.phone,
                          hin: _t(
                            'Enter your phone number',
                            'أدخل رقم هاتفك',
                          ),
                          lab: _t('Phone Number', 'رقم الهاتف'),
                          preicon: Icons.phone_outlined,
                          function: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return _t(
                                'Please enter your phone number',
                                'يرجى إدخال رقم هاتفك',
                              );
                            }

                            if (value.trim().length > 14 ||
                                value.trim().length < 9) {
                              return _t(
                                'Invalid phone number',
                                'رقم الهاتف غير صالح',
                              );
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 16),

                        // Age
                        DefaultText(
                          controller: ageController,
                          kebotype: TextInputType.number,
                          hin: _t(
                            'Enter your age ',
                            'أدخل عمرك ',
                          ),
                          lab: _t('Age ', 'العمر '),
                          preicon: Icons.cake_outlined,
                          function: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return _t('please enter your age','يرجى إدخال عمرك ');
                            }

                            final age = int.tryParse(value);

                            if (age == null || age < 1 || age > 120) {
                              return _t(
                                'Please enter a valid age',
                                'يرجى إدخال عمر صحيح',
                              );
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 16),

                        // Password
                        DefaultText(
                          controller: passwordController,
                          hin: _t(
                            'Enter your password',
                            'أدخل كلمة المرور',
                          ),
                          lab: _t('Password', 'كلمة المرور'),
                          preicon: Icons.lock_outline,
                          ispassw: true,
                          function: (value) {
                            if (value == null || value.isEmpty) {
                              return _t(
                                'Please enter your password',
                                'يرجى إدخال كلمة المرور',
                              );
                            }

                            if (value.length < 8) {
                              return _t(
                                'At least 8 characters required',
                                'يجب أن تتكون كلمة المرور من 8 أحرف على الأقل',
                              );
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 16),

                        // Confirm Password
                        DefaultText(
                          controller: confirmPasswordController,
                          hin: _t(
                            'Confirm your password',
                            'أعد إدخال كلمة المرور',
                          ),
                          lab: _t(
                            'Confirm Password',
                            'تأكيد كلمة المرور',
                          ),
                          preicon: Icons.lock_reset_outlined,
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

                        const SizedBox(height: 24),

                        TextFormField(
                          controller: addressController,
                          decoration: InputDecoration(labelText: _t('Address', 'العنوان')),
                          validator: (v) =>
                          (v ?? '').trim().isEmpty ? _t('Required', 'مطلوب') : null,
                        ),
                        const SizedBox(height: 14),

                        // Delivery Location Title
                        Text(
                          _t('Delivery Location', 'موقع التوصيل'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),

                        const SizedBox(height: 10),

                        // Choose Location
                        OutlinedButton.icon(
                          onPressed: chooseLocation,
                          icon: const Icon(Icons.location_on_outlined),
                          label: Text(
                            selectedLocation == null
                                ? _t(
                              'Choose Location on Map',
                              'اختر موقعك على الخريطة',
                            )
                                : _t(
                              'Location Selected',
                              'تم اختيار الموقع',
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.secondary,
                            side: const BorderSide(
                              color: AppColors.secondary,
                            ),
                            padding: const EdgeInsets.symmetric(
                              vertical: 15,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),

                        // Selected Coordinates
                        if (selectedLocation != null) ...[
                          const SizedBox(height: 10),

                          Text(
                            'Latitude: ${selectedLocation!.latitude.toStringAsFixed(5)}\n'
                                'Longitude: ${selectedLocation!.longitude.toStringAsFixed(5)}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.greyText,
                              fontSize: 12,
                            ),
                          ),
                        ],

                        const SizedBox(height: 26),

                        // Register Button
                        ElevatedButton(
                          onPressed: register,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.white,
                            padding: const EdgeInsets.symmetric(
                              vertical: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            _t('CREATE ACCOUNT', 'إنشاء حساب'),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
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