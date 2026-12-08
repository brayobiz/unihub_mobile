import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unihub_mobile/app/theme/app_colors.dart';
import '../features/auth/shared/providers.dart';

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    // Optimization: watch appUser for role and email verification status
    final appUser = ref.watch(appUserProvider).valueOrNull;
    final isAdmin = appUser?.isAdmin ?? false;
    final isEmailVerified = appUser?.isEmailVerified ?? true;

    return Drawer(
      backgroundColor: theme.colorScheme.surface,
      child: Column(
        children: [
          // Header / Branding
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.of(context).padding.top + 20,
              20,
              20,
            ),
            decoration: const BoxDecoration(
              color: AppColors.primary,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.hub_rounded, color: Colors.white, size: 40),
                    if (!isEmailVerified)
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).pop();
                          context.push('/verify-email');
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.warning_amber_rounded, color: Colors.white, size: 14),
                              SizedBox(width: 6),
                              Text('Verify Email', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Ulify Campus Hub',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Tools, Settings & Support',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _sectionHeader(context, 'Core Tools'),
                _drawerItem(
                  context,
                  Icons.menu_book_outlined,
                  'Study Notes',
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/notes');
                  },
                ),
                _drawerItem(
                  context,
                  Icons.bookmark_border_rounded,
                  'Saved Items',
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/saved');
                  },
                ),
                _drawerItem(
                  context,
                  Icons.verified_user_outlined,
                  'Student Verification',
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/student-verification');
                  },
                ),

                const Divider(),
                _sectionHeader(context, 'Settings'),
                _drawerItem(
                  context,
                  Icons.settings_outlined,
                  'App Settings',
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/settings');
                  },
                ),
                _drawerItem(
                  context,
                  Icons.person_outline_rounded,
                  'Profile & Account',
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/profile');
                  },
                ),

                const Divider(),
                _sectionHeader(context, 'Support'),
                _drawerItem(
                  context,
                  Icons.help_outline_rounded,
                  'Help & Support',
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/help');
                  },
                ),
                _drawerItem(
                  context,
                  Icons.info_outline,
                  'About Ulify',
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/about');
                  },
                ),

                if (isAdmin) ...[
                  const Divider(),
                  _sectionHeader(context, 'Administrative'),
                  _drawerItem(
                    context,
                    Icons.admin_panel_settings_outlined,
                    'Admin Dashboard',
                    onTap: () {
                      Navigator.of(context).pop();
                      context.push('/admin/dashboard');
                    },
                  ),
                ],
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Text(
              'v1.1.0',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Text(
        title.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _drawerItem(
    BuildContext context,
    IconData icon,
    String title, {
    Color? color,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Icon(
        icon,
        color: color ?? theme.colorScheme.onSurfaceVariant,
        size: 22,
      ),
      title: Text(
        title,
        style: theme.textTheme.titleMedium?.copyWith(
          color: color ?? theme.colorScheme.onSurface,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
      trailing: Icon(
        Icons.chevron_right,
        size: 18,
        color: color ?? theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
      ),
      onTap: onTap,
    );
  }
}