import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import '../services/auth_service.dart';
import '../services/user_data_service.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import '../widgets/glass_card.dart';
import '../widgets/platform_image.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _cloudSync = true;
  bool _notifications = true;

  Future<void> _updatePhoto() async {
    final pal = context.palette;
    showModalBottomSheet(
      context: context,
      backgroundColor: pal.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.photo_library, color: pal.primary),
              title: Text('Choose from Gallery',
                  style: TextStyle(color: pal.textPrimary)),
              onTap: () async {
                Navigator.pop(ctx);
                final picker = ImagePicker();
                final pickedFile =
                    await picker.pickImage(source: ImageSource.gallery);
                if (pickedFile != null) {
                  await UserDataService.instance
                      .updateProfilePhoto(pickedFile.path);
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColors.error),
              title: const Text('Remove Photo',
                  style: TextStyle(color: AppColors.error)),
              onTap: () async {
                Navigator.pop(ctx);
                await UserDataService.instance.updateProfilePhoto(null);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showEditProfileDialog(BuildContext context, String currentName) {
    final pal = context.palette;
    final controller = TextEditingController(text: currentName);
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: pal.surface,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: pal.border)),
              title: Text('Edit Display Name',
                  style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      'Enter the name you would like to see on your home screen.',
                      style: TextStyle(color: pal.textSecondary, fontSize: 13)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    style: TextStyle(color: pal.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'e.g. Alex',
                      hintStyle: TextStyle(color: pal.textSecondary),
                      filled: true,
                      fillColor: pal.mutedFill,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: pal.primary, width: 1.5),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(ctx),
                  child: Text('Cancel',
                      style: TextStyle(color: pal.textSecondary)),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final newName = controller.text.trim();
                          if (newName.isEmpty) return;
                          setDialogState(() => isSaving = true);
                          try {
                            await UserDataService.instance
                                .updateUserName(newName);
                            if (ctx.mounted) {
                              Navigator.pop(ctx);
                            }
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Profile name updated!'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          } catch (e) {
                            setDialogState(() => isSaving = false);
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: pal.primary,
                    foregroundColor: pal.onPrimary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: isSaving
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: pal.onPrimary),
                        )
                      : const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: pal.backgroundGradient),
        child: SafeArea(
          child: StreamBuilder<UserStats>(
            stream: UserDataService.instance.streamUserStats(),
            builder: (context, snapshot) {
              final stats = snapshot.data ?? const UserStats();

              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: _buildHeader()),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        _buildUserCard(stats),
                        const SizedBox(height: 16),
                        _buildJourneyStats(stats),
                        const SizedBox(height: 16),
                        _buildDataPrivacy(),
                        const SizedBox(height: 16),
                        _buildSettings(),
                        const SizedBox(height: 16),
                        _buildAccountActions(
                            context,
                            stats.fullName.isNotEmpty
                                ? stats.fullName
                                : stats.displayName),
                        const SizedBox(height: 16),
                        _buildPrivacyNotice(),
                        const SizedBox(height: 24),
                        Text(
                          'Version 1.0.0 · © 2026 My Emotional Buddy',
                          textAlign: TextAlign.center,
                          style:
                              TextStyle(color: pal.textSecondary, fontSize: 12),
                        ),
                      ]),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final pal = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      decoration: BoxDecoration(gradient: pal.headerGradient),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Profile & Settings',
              style: TextStyle(
                  color: pal.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('Manage your account & preferences',
              style: TextStyle(color: pal.textSecondary, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildUserCard(UserStats stats) {
    final pal = context.palette;
    final user = FirebaseAuth.instance.currentUser;
    final displayName = stats.fullName.isNotEmpty
        ? stats.fullName
        : stats.displayName.isNotEmpty
            ? stats.displayName
            : (user?.email != null && user!.email!.isNotEmpty)
                ? user.email!.split('@').first
                : 'User';
    final email =
        stats.email.isNotEmpty ? stats.email : (user?.email ?? 'No email');
    final initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U';
    final isVerified = user?.emailVerified ?? false;

    return GlassCard(
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              GestureDetector(
                onTap: _updatePhoto,
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    gradient: pal.primaryGradient,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: pal.primary.withValues(alpha: 0.35),
                          blurRadius: 20,
                          spreadRadius: 3)
                    ],
                    image: stats.profilePhotoPath != null
                        ? DecorationImage(
                            image:
                                platformImageProvider(stats.profilePhotoPath!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: stats.profilePhotoPath == null
                      ? Center(
                          child: Text(initial,
                              style: TextStyle(
                                  color: pal.onPrimary,
                                  fontSize: 34,
                                  fontWeight: FontWeight.bold)),
                        )
                      : null,
                ),
              ),
              GestureDetector(
                onTap: _updatePhoto,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: pal.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: pal.border, width: 2),
                  ),
                  child: Icon(Icons.camera_alt, color: pal.primary, size: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(displayName,
              style: TextStyle(
                  color: pal.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          Text(email, style: TextStyle(color: pal.textSecondary, fontSize: 14)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
              border:
                  Border.all(color: AppColors.success.withValues(alpha: 0.35)),
            ),
            child: Text(
              isVerified ? '✓ Verified Account' : '✓ Firebase User',
              style: const TextStyle(
                  color: AppColors.success,
                  fontSize: 13,
                  fontWeight: FontWeight.w500),
            ),
          ),
          if (stats.dateOfBirth != null || stats.firstLoginDate != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: pal.mutedFill,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  if (stats.dateOfBirth != null)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Date of Birth',
                            style: TextStyle(
                                color: pal.textSecondary, fontSize: 13)),
                        Text(stats.dateOfBirth!,
                            style: TextStyle(
                                color: pal.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w500)),
                      ],
                    ),
                  if (stats.dateOfBirth != null && stats.firstLoginDate != null)
                    const SizedBox(height: 8),
                  if (stats.firstLoginDate != null)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Joined',
                            style: TextStyle(
                                color: pal.textSecondary, fontSize: 13)),
                        Text(stats.firstLoginDate!.split(' ')[0],
                            style: TextStyle(
                                color: pal.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w500)),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildJourneyStats(UserStats stats) {
    final pal = context.palette;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your Journey (Real-Time)',
              style: TextStyle(
                  color: pal.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 15)),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _statItem('${stats.entriesCount}', 'Entries'),
              _divider(),
              _statItem('${stats.streak}d', 'Streak'),
              _divider(),
              _statItem('${stats.stability}%', 'Stability'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statItem(String value, String label) {
    final pal = context.palette;
    return Column(
      children: [
        ShaderMask(
          shaderCallback: (bounds) => pal.primaryGradient.createShader(bounds),
          child: Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 5),
        Text(label, style: TextStyle(color: pal.textSecondary, fontSize: 12)),
      ],
    );
  }

  Widget _divider() {
    return Container(width: 1, height: 40, color: context.palette.border);
  }

  Widget _buildDataPrivacy() {
    final pal = context.palette;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Data & Privacy',
              style: TextStyle(
                  color: pal.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 15)),
          const SizedBox(height: 14),
          _settingsRow(
            icon: Icons.cloud_done_rounded,
            iconColor: pal.primary,
            label: 'Cloud Sync',
            subtitle: 'Sync entries with Firebase',
            trailing: Switch(
              value: _cloudSync,
              onChanged: (v) => setState(() => _cloudSync = v),
            ),
          ),
          Divider(height: 20, color: pal.border),
          _settingsRow(
            icon: Icons.download_rounded,
            iconColor: pal.secondary,
            label: 'Export Data',
            subtitle: 'Download your diary as JSON',
            trailing:
                Icon(Icons.chevron_right_rounded, color: pal.textSecondary),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Exporting diary data...'),
                  backgroundColor: pal.primary,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSettings() {
    final pal = context.palette;
    final themeController = ThemeScope.of(context);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Preferences',
              style: TextStyle(
                  color: pal.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 15)),
          const SizedBox(height: 14),
          _settingsRow(
            icon: Icons.notifications_rounded,
            iconColor: pal.accent,
            label: 'Daily Reminder',
            subtitle: 'Evening reflection notification',
            trailing: Switch(
              value: _notifications,
              onChanged: (v) => setState(() => _notifications = v),
            ),
          ),
          Divider(height: 20, color: pal.border),
          _settingsRow(
            icon: themeController.isDark
                ? Icons.dark_mode_rounded
                : Icons.light_mode_rounded,
            iconColor: pal.primary,
            label: 'Dark Theme',
            subtitle: themeController.isDark
                ? 'Comfortable nighttime mode'
                : 'Switch to a calm night palette',
            trailing: Switch(
              value: themeController.isDark,
              onChanged: (v) => themeController.setDarkMode(v),
            ),
          ),
          Divider(height: 20, color: pal.border),
          _settingsRow(
            icon: Icons.help_outline_rounded,
            iconColor: pal.secondary,
            label: 'Help & Support',
            subtitle: 'FAQs and contact',
            trailing:
                Icon(Icons.chevron_right_rounded, color: pal.textSecondary),
            onTap: () {},
          ),
        ],
      ),
    );
  }

  Widget _settingsRow({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String subtitle,
    required Widget trailing,
    VoidCallback? onTap,
  }) {
    final pal = context.palette;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        color: pal.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: TextStyle(color: pal.textSecondary, fontSize: 12)),
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
  }

  Widget _buildAccountActions(BuildContext context, String currentName) {
    final pal = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          onTap: () => _showEditProfileDialog(context, currentName),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: pal.mutedFill,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: pal.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.edit_rounded, color: pal.textPrimary, size: 18),
                const SizedBox(width: 8),
                Text('Edit Display Name',
                    style: TextStyle(
                        color: pal.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 15)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () async {
            await AuthService().signOut();
            if (context.mounted) {
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/wrapper',
                (route) => false,
              );
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.logout_rounded, color: AppColors.error, size: 18),
                SizedBox(width: 8),
                Text('Sign Out',
                    style: TextStyle(
                        color: AppColors.error,
                        fontWeight: FontWeight.w600,
                        fontSize: 15)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPrivacyNotice() {
    final pal = context.palette;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: pal.supportiveGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: pal.onPrimary.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.lock_rounded, color: pal.onPrimary, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your Privacy Matters',
                    style: TextStyle(
                        color: pal.onPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 14)),
                const SizedBox(height: 5),
                Text(
                  'All emotional data is encrypted and stored securely in Firebase. We never share your personal information.',
                  style: TextStyle(
                      color: pal.onPrimary.withValues(alpha: 0.9),
                      fontSize: 12,
                      height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
