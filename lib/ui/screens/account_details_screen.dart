import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/game_theme.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import 'auth_page.dart';

class AccountDetailsScreen extends ConsumerStatefulWidget {
  const AccountDetailsScreen({super.key});

  @override
  ConsumerState<AccountDetailsScreen> createState() => _AccountDetailsScreenState();
}

class _AccountDetailsScreenState extends ConsumerState<AccountDetailsScreen> {
  void _showEditUsernameDialog(String current) {
    final controller = TextEditingController(text: current);
    String? usernameError;
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            void submitUsername() {
              final text = controller.text.trim();
              if (text.isEmpty) {
                setDialogState(() => usernameError = 'Username is required');
                return;
              }
              ref.read(profileProvider.notifier).updateUsername(text);
              Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    behavior: SnackBarBehavior.floating,
                    content: Text('Username updated successfully.'),
                    duration: Duration(seconds: 2),
                  ),
                );
              }
            }

            return AlertDialog(
              backgroundColor: isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Text(
                'Change Username',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary,
                ),
              ),
              content: TextField(
                controller: controller,
                autofocus: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => submitUsername(),
                onChanged: (val) {
                  if (usernameError != null && val.trim().isNotEmpty) {
                    setDialogState(() => usernameError = null);
                  }
                },
                style: TextStyle(
                  color: isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: isDark ? GameTheme.darkSurface : GameTheme.lightSurface,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  errorText: usernameError,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: usernameError != null
                          ? GameTheme.accentRuby
                          : (isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: usernameError != null ? GameTheme.accentRuby : GameTheme.primary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel', style: TextStyle(color: GameTheme.textMuted)),
                ),
                ElevatedButton(
                  onPressed: submitUsername,
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showChangePasswordDialog() {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    final otpController = TextEditingController();
    String? localError;
    bool isSubmitting = false;
    bool obscureCurrent = true;
    bool obscureNew = true;
    bool awaitingOtp = false;

    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return AlertDialog(
              backgroundColor: isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Text(
                awaitingOtp ? 'Verify Password Change' : 'Change Password',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (localError != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: GameTheme.accentRuby.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: GameTheme.accentRuby.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded, size: 16, color: GameTheme.accentRuby),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                localError!,
                                style: const TextStyle(fontSize: 12, color: GameTheme.accentRuby),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (!awaitingOtp) ...[
                      Text(
                        'Current Password',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      TextField(
                        controller: currentPasswordController,
                        obscureText: obscureCurrent,
                        style: TextStyle(color: isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: isDark ? GameTheme.darkSurface : GameTheme.lightSurface,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          suffixIcon: IconButton(
                            icon: Icon(obscureCurrent ? Icons.visibility_off : Icons.visibility, size: 18),
                            onPressed: () => setDialogState(() => obscureCurrent = !obscureCurrent),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'New Password',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      TextField(
                        controller: newPasswordController,
                        obscureText: obscureNew,
                        style: TextStyle(color: isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: isDark ? GameTheme.darkSurface : GameTheme.lightSurface,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          suffixIcon: IconButton(
                            icon: Icon(obscureNew ? Icons.visibility_off : Icons.visibility, size: 18),
                            onPressed: () => setDialogState(() => obscureNew = !obscureNew),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Confirm New Password',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      TextField(
                        controller: confirmPasswordController,
                        obscureText: obscureNew,
                        style: TextStyle(color: isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: isDark ? GameTheme.darkSurface : GameTheme.lightSurface,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ] else ...[
                      Text(
                        'A 6-digit verification code has been dispatched to your email address. Enter the code below to finalize your new password.',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Verification Code',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      TextField(
                        controller: otpController,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          letterSpacing: 6,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary,
                        ),
                        decoration: InputDecoration(
                          counterText: '',
                          filled: true,
                          fillColor: isDark ? GameTheme.darkSurface : GameTheme.lightSurface,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          hintText: '000000',
                          hintStyle: const TextStyle(letterSpacing: 6, color: GameTheme.textMuted),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                  child: const Text('Cancel', style: TextStyle(color: GameTheme.textMuted)),
                ),
                ElevatedButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          if (!awaitingOtp) {
                            final cur = currentPasswordController.text;
                            final np = newPasswordController.text;
                            final cp = confirmPasswordController.text;

                            if (cur.isEmpty || np.isEmpty) {
                              setDialogState(() => localError = 'Please fill in all password fields');
                              return;
                            }
                            final complexityError = AuthNotifier.validatePasswordComplexity(np);
                            if (complexityError != null) {
                              setDialogState(() => localError = complexityError);
                              return;
                            }
                            if (np != cp) {
                              setDialogState(() => localError = 'New passwords do not match');
                              return;
                            }

                            setDialogState(() {
                              isSubmitting = true;
                              localError = null;
                            });

                            final code = await ref.read(authProvider.notifier).generatePasswordChangeOtp(
                                  currentPassword: cur,
                                  newPassword: np,
                                );

                            if (!ctx.mounted) return;

                            if (code != null) {
                              setDialogState(() {
                                isSubmitting = false;
                                awaitingOtp = true;
                                localError = null;
                              });
                            } else {
                              final err = ref.read(authProvider).errorMessage ?? 'Password verification failed';
                              setDialogState(() {
                                isSubmitting = false;
                                localError = err;
                              });
                            }
                          } else {
                            final code = otpController.text.trim();
                            if (code.length != 6) {
                              setDialogState(() => localError = 'Please enter the 6-digit verification code');
                              return;
                            }

                            setDialogState(() {
                              isSubmitting = true;
                              localError = null;
                            });

                            final ok = await ref.read(authProvider.notifier).verifyOtpAndChangePassword(code);

                            if (!ctx.mounted) return;

                            if (ok) {
                              Navigator.pop(ctx);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Password updated successfully.')),
                                );
                              }
                            } else {
                              final err = ref.read(authProvider).errorMessage ?? 'Verification code invalid';
                              setDialogState(() {
                                isSubmitting = false;
                                localError = err;
                              });
                            }
                          }
                        },
                  child: isSubmitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(awaitingOtp ? 'Confirm & Update' : 'Send Verification Code'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showSignOutDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Sign Out'),
          content: const Text(
            'Are you sure you want to sign out? Your habits and pet progress remain safely stored in your account.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: GameTheme.textMuted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: GameTheme.accentRuby,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                await ref.read(authProvider.notifier).signOut();
                if (!mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Signed out successfully.')),
                );
              },
              child: const Text('Sign Out'),
            ),
          ],
        );
      },
    );
  }

  void _showDeleteAccountDialog() {
    final otpController = TextEditingController();
    String? localError;
    bool isSubmitting = false;
    bool awaitingOtp = false;

    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return AlertDialog(
              backgroundColor: isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Text(
                awaitingOtp ? 'Verify Account Deletion' : 'Delete Account & Data',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: GameTheme.accentRuby,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (localError != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: GameTheme.accentRuby.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: GameTheme.accentRuby.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded, size: 16, color: GameTheme.accentRuby),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                localError!,
                                style: const TextStyle(fontSize: 12, color: GameTheme.accentRuby),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (!awaitingOtp) ...[
                      Text(
                        'Are you sure you want to permanently delete your account? All habits, companion pets, streak records, and cloud rankings will be erased. This action cannot be reversed.',
                        style: TextStyle(
                          color: isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'A 6-digit confirmation code will be sent to your registered email address before account deletion proceeds.',
                        style: TextStyle(
                          color: isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ] else ...[
                      Text(
                        'A 6-digit deletion code has been sent to your email. Enter the code below to permanently erase your account.',
                        style: TextStyle(
                          color: isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Deletion Code',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      TextField(
                        controller: otpController,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          letterSpacing: 6,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary,
                        ),
                        decoration: InputDecoration(
                          counterText: '',
                          filled: true,
                          fillColor: isDark ? GameTheme.darkSurface : GameTheme.lightSurface,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          hintText: '000000',
                          hintStyle: const TextStyle(letterSpacing: 6, color: GameTheme.textMuted),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                  child: const Text('Cancel', style: TextStyle(color: GameTheme.textMuted)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GameTheme.accentRuby,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          if (!awaitingOtp) {
                            setDialogState(() {
                              isSubmitting = true;
                              localError = null;
                            });

                            final code = await ref.read(authProvider.notifier).generateDeleteAccountOtp();

                            if (!ctx.mounted) return;

                            if (code != null) {
                              setDialogState(() {
                                isSubmitting = false;
                                awaitingOtp = true;
                                localError = null;
                              });
                            } else {
                              final err = ref.read(authProvider).errorMessage ?? 'Failed to send deletion code';
                              setDialogState(() {
                                isSubmitting = false;
                                localError = err;
                              });
                            }
                          } else {
                            final code = otpController.text.trim();
                            if (code.length != 6) {
                              setDialogState(() => localError = 'Please enter the 6-digit verification code');
                              return;
                            }

                            setDialogState(() {
                              isSubmitting = true;
                              localError = null;
                            });

                            final ok = await ref.read(authProvider.notifier).verifyOtpAndDeleteAccount(code);

                            if (!ctx.mounted) return;

                            if (ok) {
                              Navigator.pop(ctx);
                              if (!mounted) return;
                              Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute(builder: (_) => const AuthPage(isInitialAuth: true)),
                                (route) => false,
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Account permanently deleted.')),
                              );
                            } else {
                              final err = ref.read(authProvider).errorMessage ?? 'Invalid deletion code';
                              setDialogState(() {
                                isSubmitting = false;
                                localError = err;
                              });
                            }
                          }
                        },
                  child: isSubmitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(awaitingOtp ? 'Confirm Deletion' : 'Send Deletion Code'),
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
    final authState = ref.watch(authProvider);
    final profile = ref.watch(profileProvider);
    final isGuest = authState.isGuest;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard;
    final borderColor = isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder;
    final textPrimary = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final textSecondary = isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Account Details',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Account Overview Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: (isGuest ? GameTheme.textMuted : GameTheme.accentEmerald).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: (isGuest ? GameTheme.textMuted : GameTheme.accentEmerald).withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            isGuest ? 'GUEST SESSION' : 'SYNCED ACCOUNT',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.6,
                              color: isGuest ? GameTheme.textMuted : GameTheme.accentEmerald,
                            ),
                          ),
                        ),
                        if (isGuest)
                          TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const AuthPage()),
                              );
                            },
                            child: const Text(
                              'Sign In / Link',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: GameTheme.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isGuest ? 'Guest Adventurer' : authState.user!.displayName,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isGuest
                          ? 'Progress is saved locally on this device. Create or link an account to sync progress across devices.'
                          : authState.user!.email,
                      style: TextStyle(
                        fontSize: 13,
                        color: textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Profile & Personal Info
              const Text(
                'PROFILE SETTINGS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: GameTheme.textMuted,
                ),
              ),
              const SizedBox(height: 8),

              Container(
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  children: [
                    _buildTile(
                      icon: Icons.person_outline_rounded,
                      title: 'Adventurer Username',
                      subtitle: profile.username,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                      onTap: () => _showEditUsernameDialog(profile.username),
                    ),
                    Divider(color: borderColor, height: 1),
                    _buildTile(
                      icon: Icons.shield_outlined,
                      title: 'Streak Freeze Shields',
                      subtitle: '${profile.streakShields} Available',
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'You have ${profile.streakShields} shields protecting your streak against missed days.',
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Security & Actions
              if (!isGuest) ...[
                const Text(
                  'SECURITY & SESSION',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: GameTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 8),

                Container(
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    children: [
                      _buildTile(
                        icon: Icons.lock_reset_rounded,
                        title: 'Change Password',
                        subtitle: 'Update account password',
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                        onTap: _showChangePasswordDialog,
                      ),
                      Divider(color: borderColor, height: 1),
                      _buildTile(
                        icon: Icons.logout_rounded,
                        title: 'Sign Out',
                        titleColor: GameTheme.textMuted,
                        iconColor: GameTheme.textMuted,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                        onTap: _showSignOutDialog,
                      ),
                      Divider(color: borderColor, height: 1),
                      _buildTile(
                        icon: Icons.delete_forever_rounded,
                        title: 'Delete Account & Data',
                        subtitle: 'Permanent deletion',
                        titleColor: GameTheme.accentRuby,
                        iconColor: GameTheme.accentRuby,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                        onTap: _showDeleteAccountDialog,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Color? titleColor,
    Color? iconColor,
    required Color textPrimary,
    required Color textSecondary,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: iconColor ?? textSecondary),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: titleColor ?? textPrimary,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: GameTheme.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: GameTheme.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
