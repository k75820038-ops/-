import 'package:flutter/material.dart';
import 'package:library_app/screens/my_report_screen.dart';

import '../models/user_profile.dart';
import '../providers/locale_provider.dart';
import '../repositories/profile_repository.dart';
import '../theme/app_colors.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';
import 'reading_history_screen.dart';

class ProfileScreen extends StatefulWidget {
  final ProfileRepository profileRepository;
  final LocaleProvider localeProvider;
  final VoidCallback onLogout;

  const ProfileScreen({
    super.key,
    required this.profileRepository,
    required this.localeProvider,
    required this.onLogout,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<UserProfile> _profileFuture;

  bool get _isArabic => widget.localeProvider.isArabic;

  String _tr(String english, String arabic) {
    return _isArabic ? arabic : english;
  }

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  void _loadProfile() {
    _profileFuture = widget.profileRepository.fetchProfile();
  }

  void _retryLoading() {
    setState(_loadProfile);
  }

  Future<void> _openEditProfile(UserProfile profile) async {
    final updatedProfile = await Navigator.push<UserProfile>(
      context,
      MaterialPageRoute(
        builder: (context) => EditProfileScreen(
          profile: profile,
          profileRepository: widget.profileRepository,
        ),
      ),
    );

    if (!mounted || updatedProfile == null) return;

    setState(() {
      _profileFuture = Future.value(updatedProfile);
    });
  }

  void _openChangePassword() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            ChangePasswordScreen(profileRepository: widget.profileRepository),
      ),
    );
  }

  void _openReadingHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ReadingHistoryScreen()),
    );
  }

  Future<void> _openLanguageSettings() async {
    final currentLanguage = widget.localeProvider.locale.languageCode;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.card,
          title: Text(
            _tr('Choose Language', 'اختر اللغة'),
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('English'),
                trailing: currentLanguage == 'en'
                    ? const Icon(Icons.check_circle, color: AppColors.secondary)
                    : null,
                onTap: () async {
                  Navigator.pop(dialogContext);
                  await _changeLanguage('en');
                },
              ),
              ListTile(
                title: const Text('العربية'),
                trailing: currentLanguage == 'ar'
                    ? const Icon(Icons.check_circle, color: AppColors.secondary)
                    : null,
                onTap: () async {
                  Navigator.pop(dialogContext);
                  await _changeLanguage('ar');
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _changeLanguage(String languageCode) async {
    await widget.localeProvider.changeLanguage(languageCode);
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            _tr('Confirm Logout', 'تأكيد تسجيل الخروج'),
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            _tr(
              'Are you sure you want to leave the application?',
              'هل أنت متأكد أنك تريد الخروج من التطبيق؟',
            ),
            style: const TextStyle(color: AppColors.greyText),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(
                _tr('Cancel', 'إلغاء'),
                style: const TextStyle(color: AppColors.greyText),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: AppColors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(_tr('Logout', 'تسجيل الخروج')),
            ),
          ],
        );
      },
    );

    if (shouldLogout == true && mounted) {
      widget.onLogout();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _tr('My Profile', 'ملفي الشخصي'),
          style: const TextStyle(
            color: AppColors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        backgroundColor: AppColors.lightBrown,
        elevation: 0,
      ),
      body: FutureBuilder<UserProfile>(
        future: _profileFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.secondary),
            );
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return _buildErrorState();
          }

          return _buildProfileContent(snapshot.data!);
        },
      ),
    );
  }

  Widget _buildProfileContent(UserProfile profile) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 15),

          _buildProfileHeader(profile),

          const SizedBox(height: 25),

          Text(
            _tr('Account Information', 'معلومات الحساب'),
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          _buildInfoCard(profile),

          const SizedBox(height: 25),

          Text(
            _tr('Account Settings', 'إعدادات الحساب'),
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          _buildMenuCard(
            icon: Icons.edit_outlined,
            title: _tr('Edit Profile', 'تعديل الملف الشخصي'),
            subtitle: _tr(
              'Update your name and phone number',
              'تعديل الاسم ورقم الهاتف',
            ),
            onTap: () => _openEditProfile(profile),
          ),

          _buildMenuCard(
            icon: Icons.lock_outline,
            title: _tr('Change Password', 'تغيير كلمة المرور'),
            subtitle: _tr(
              'Update your account password',
              'تحديث كلمة مرور الحساب',
            ),
            onTap: _openChangePassword,
          ),

          _buildMenuCard(
            icon: Icons.assessment_outlined,
            title: _tr('My report', 'تقريري'),
            subtitle: _tr('Borrowed and overdue books', 'الكتب المستعارة والمتأخرة'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MyReportScreen()),
            ),
          ),

          _buildMenuCard(
            icon: Icons.menu_book_outlined,
            title: _tr('Reading History', 'سجل القراءة'),
            subtitle: _tr(
              'View your previously read books',
              'عرض الكتب التي قرأتها سابقاً',
            ),
            onTap: _openReadingHistory,
          ),

          _buildMenuCard(
            icon: Icons.language,
            title: _tr('Language', 'اللغة'),
            subtitle: _tr(
              'Choose your preferred app language',
              'اختيار لغة التطبيق المفضلة',
            ),
            onTap: _openLanguageSettings,
          ),

          _buildMenuCard(
            icon: Icons.logout,
            title: _tr('Logout', 'تسجيل الخروج'),
            subtitle: _tr('Sign out of your account', 'تسجيل الخروج من حسابك'),
            isLast: true,
            onTap: _confirmLogout,
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeader(UserProfile profile) {
    return Column(
      children: [
        CircleAvatar(
          radius: 48,
          backgroundColor: AppColors.beige,
          backgroundImage:
              profile.profileImageUrl != null &&
                  profile.profileImageUrl!.isNotEmpty
              ? NetworkImage(profile.profileImageUrl!)
              : null,
          child:
              profile.profileImageUrl == null ||
                  profile.profileImageUrl!.isEmpty
              ? const Icon(Icons.person, size: 55, color: AppColors.primary)
              : null,
        ),

        const SizedBox(height: 12),

        Text(
          profile.fullName,
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 5),

        Text(
          profile.phoneNumber,
          style: const TextStyle(color: AppColors.greyText, fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildInfoCard(UserProfile profile) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          _buildInfoRow(
            Icons.person_outline,
            _tr('Full Name', 'الاسم الكامل'),
            profile.fullName,
          ),

          const Divider(color: AppColors.divider, height: 25),

          _buildInfoRow(
            Icons.phone_outlined,
            _tr('Phone Number', 'رقم الهاتف'),
            profile.phoneNumber,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String title, String value) {
    return Row(
      children: [
        Icon(icon, color: AppColors.secondary, size: 22),

        const SizedBox(width: 12),

        Expanded(
          child: Text(
            title,
            style: const TextStyle(color: AppColors.greyText, fontSize: 14),
          ),
        ),

        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              color: AppColors.darkText,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMenuCard({
    required IconData icon,
    required String title,
    required String subtitle,
    bool isLast = false,
    VoidCallback? onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        leading: Icon(
          icon,
          color: isLast ? AppColors.secondary : AppColors.lightBrown,
          size: 25,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isLast ? AppColors.secondary : AppColors.primary,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: AppColors.greyText, fontSize: 12),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          color: AppColors.greyText,
          size: 16,
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              color: AppColors.secondary,
              size: 45,
            ),

            const SizedBox(height: 12),

            Text(
              _tr(
                'Unable to load profile information',
                'تعذر تحميل معلومات الملف الشخصي',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 15),

            ElevatedButton(
              onPressed: _retryLoading,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
              ),
              child: Text(_tr('Try Again', 'إعادة المحاولة')),
            ),
          ],
        ),
      ),
    );
  }
}
