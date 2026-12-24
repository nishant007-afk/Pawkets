import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../../services/feedback_service.dart';
import '../widgets/otp_digit_input.dart';
import '../widgets/pawkets_icons.dart';
import '../widgets/user_avatar_badge.dart';
import 'auth_page.dart';

class AccountDetailsScreen extends ConsumerStatefulWidget {
  const AccountDetailsScreen({super.key});

  @override
  ConsumerState<AccountDetailsScreen> createState() =>
      _AccountDetailsScreenState();
}

class _AccountDetailsScreenState extends ConsumerState<AccountDetailsScreen> {
  bool _dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  Color _muted(BuildContext c) =>
      _dark(c) ? GameTheme.darkTextMuted : GameTheme.lightTextMuted;
  Color _primary(BuildContext c) =>
      _dark(c) ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
  Color _secondary(BuildContext c) =>
      _dark(c) ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;
  Color _surface(BuildContext c) =>
      _dark(c) ? GameTheme.darkSurface : GameTheme.surfaceRaised;
  Color _border(BuildContext c) =>
      _dark(c) ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder;
  Color _card(BuildContext c) =>
      _dark(c) ? GameTheme.darkSurfaceCard : GameTheme.surface;

  InputDecoration _dec(
    BuildContext c, {
    String? hint,
    Widget? suffix,
    String? error,
  }) {
    final b = _border(c), s = _surface(c);
    return InputDecoration(
      filled: true,
      fillColor: s,
      hintText: hint,
      hintStyle: TextStyle(color: _muted(c), fontSize: 13),
      errorText: error,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(GameRadius.md),
        borderSide: BorderSide(color: b, width: 0.8),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(GameRadius.md),
        borderSide: BorderSide(
          color: error != null ? GameTheme.accentRuby : b,
          width: 0.8,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(GameRadius.md),
        borderSide: BorderSide(
          color: error != null ? GameTheme.accentRuby : GameTheme.primary,
          width: 1.2,
        ),
      ),
      suffixIcon: suffix,
    );
  }

  Widget _handleBar(BuildContext c) => Center(
    child: Container(
      width: 32,
      height: 3.5,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: _muted(c).withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );

  Widget _err(String msg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    margin: const EdgeInsets.only(bottom: 14),
    decoration: BoxDecoration(
      color: GameTheme.accentRuby.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(GameRadius.sm),
      border: Border.all(
        color: GameTheme.accentRuby.withValues(alpha: 0.25),
        width: 0.8,
      ),
    ),
    child: Row(
      children: [
        const Icon(
          Icons.error_outline_rounded,
          size: 16,
          color: GameTheme.accentRuby,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            msg,
            style: const TextStyle(
              fontSize: 12,
              color: GameTheme.accentRuby,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _title(BuildContext c, String t, {Color? color}) => Text(
    t,
    style: TextStyle(
      fontFamily: GameTextStyles.displayFamily,
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: color ?? _primary(c),
    ),
  );
  Widget _label(BuildContext c, String t) => Text(
    t,
    style: TextStyle(
      fontFamily: GameTextStyles.bodyFamily,
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: _secondary(c),
    ),
  );

  Future<T?> _showSmoothSheet<T>({
    required WidgetBuilder builder,
    bool isScrollControlled = true,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      backgroundColor: Colors.transparent,
      sheetAnimationStyle: AnimationStyle(
        duration: const Duration(milliseconds: 300),
        reverseDuration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
      builder: (ctx) => RepaintBoundary(child: builder(ctx)),
    );
  }

  // ─── Edit Username Sheet ──────────────────────────────────────────────
  void _showEditUsernameDialog(String current) {
    final ctrl = TextEditingController(text: current);
    String? err;

    _showSmoothSheet(
      builder: (ctx) => StatefulBuilder(
        builder: (dc, set) {
          void submit() {
            final t = ctrl.text.trim();
            if (t.isEmpty) {
              set(() => err = 'Username is required');
              return;
            }
            ref.read(profileProvider.notifier).updateUsername(t);
            FeedbackService.lightTap();
            Navigator.pop(ctx);
            if (mounted) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(
                    behavior: SnackBarBehavior.floating,
                    content: Text('Username updated successfully.'),
                    duration: Duration(seconds: 2),
                  ),
                );
            }
          }

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: _card(ctx),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(GameRadius.xxl),
                ),
                border: Border.all(color: _border(ctx)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              // Scrollable: with the keyboard open on short screens the
              // non-scrollable Column overflowed and hid the buttons.
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _handleBar(ctx),
                    _title(ctx, 'Change Username'),
                    const SizedBox(height: 6),
                    Text(
                      'Choose a display name shown on the leaderboard.',
                      style: TextStyle(fontSize: 12.5, color: _secondary(ctx)),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: ctrl,
                      autofocus: true,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => submit(),
                      onChanged: (v) {
                        if (err != null && v.trim().isNotEmpty) {
                          set(() => err = null);
                        }
                      },
                      style: TextStyle(color: _primary(ctx)),
                      decoration: _dec(
                        ctx,
                        hint: 'Enter new username',
                        error: err,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: BorderSide(color: _border(ctx)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  GameRadius.lg,
                                ),
                              ),
                            ),
                            onPressed: () => Navigator.pop(ctx),
                            child: Text(
                              'Cancel',
                              style: TextStyle(
                                color: _secondary(ctx),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: GameTheme.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  GameRadius.lg,
                                ),
                              ),
                              elevation: 0,
                            ),
                            onPressed: submit,
                            child: const Text(
                              'Save Username',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── Edit Display Name Sheet ──────────────────────────────────────────
  void _showEditDisplayNameDialog(String current) {
    final ctrl = TextEditingController(text: current);
    String? err;

    _showSmoothSheet(
      builder: (ctx) => StatefulBuilder(
        builder: (dc, set) {
          void submit() {
            final t = ctrl.text.trim();
            if (t.isEmpty) {
              set(() => err = 'Display name cannot be empty');
              return;
            }
            ref
                .read(profileProvider.notifier)
                .updateProfileDetails(displayName: t);
            FeedbackService.lightTap();
            Navigator.pop(ctx);
            if (mounted) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(
                    behavior: SnackBarBehavior.floating,
                    content: Text('Display name updated successfully.'),
                    duration: Duration(seconds: 2),
                  ),
                );
            }
          }

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: _card(ctx),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(GameRadius.xxl),
                ),
                border: Border.all(color: _border(ctx)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _handleBar(ctx),
                    _title(ctx, 'Edit Display Name'),
                    const SizedBox(height: 4),
                    Text(
                      'Your friendly companion name shown across your sanctuary.',
                      style: TextStyle(fontSize: 13, color: _muted(ctx)),
                    ),
                    const SizedBox(height: 16),
                    if (err != null) _err(err!),
                    _label(ctx, 'DISPLAY NAME'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: ctrl,
                      autofocus: true,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _primary(ctx),
                      ),
                      decoration: _dec(ctx, hint: 'e.g. Luna Explorer'),
                      onSubmitted: (_) => submit(),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: _border(ctx)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  GameRadius.lg,
                                ),
                              ),
                            ),
                            onPressed: () => Navigator.pop(ctx),
                            child: Text(
                              'Cancel',
                              style: TextStyle(
                                color: _secondary(ctx),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: GameTheme.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  GameRadius.lg,
                                ),
                              ),
                              elevation: 0,
                            ),
                            onPressed: submit,
                            child: const Text(
                              'Save Name',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _handleExportData() {
    final profile = ref.read(profileProvider);
    final pet = ref.read(petProvider);
    final habits = ref.read(habitsProvider);
    final exportMap = {
      'pawkets_version': '1.2.0',
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'profile': profile.toJson(),
      'pet': pet.toJson(),
      'habits': habits.map((h) => h.toJson()).toList(),
    };
    FeedbackService.lightTap();
    final jsonStr = const JsonEncoder.withIndent('  ').convert(exportMap);
    Clipboard.setData(ClipboardData(text: jsonStr));

    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              'Habit & pet backup data copied to clipboard! Save it safely.',
            ),
            duration: Duration(seconds: 3),
          ),
        );
    }
  }

  // ─── Change Password Sheet ────────────────────────────────────────────
  void _showChangePasswordDialog() {
    final curCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confCtrl = TextEditingController();
    final otpCtrl = TextEditingController();
    String? localErr;
    bool submitting = false;
    bool obsCur = true;
    bool obsNew = true;
    bool otpPhase = false;

    _showSmoothSheet(
      builder: (ctx) => StatefulBuilder(
        builder: (dc, set) {
          Widget pwField(
            TextEditingController ctrl,
            String label,
            bool obs,
            VoidCallback toggle,
          ) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _label(ctx, label),
              const SizedBox(height: 6),
              TextField(
                controller: ctrl,
                obscureText: obs,
                style: TextStyle(color: _primary(ctx)),
                decoration: _dec(
                  ctx,
                  suffix: IconButton(
                    icon: Icon(
                      obs
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 18,
                    ),
                    onPressed: toggle,
                    tooltip: 'Toggle password visibility',
                  ),
                ),
              ),
            ],
          );

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: _card(ctx),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(GameRadius.xxl),
                ),
                border: Border.all(color: _border(ctx)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _handleBar(ctx),
                    _title(
                      ctx,
                      otpPhase ? 'Verify Password Change' : 'Change Password',
                    ),
                    const SizedBox(height: 6),
                    Text(
                      otpPhase
                          ? 'A 6-digit verification code was sent to your registered email. Enter it below to confirm.'
                          : 'Update your account password with at least 8 characters.',
                      style: TextStyle(fontSize: 12.5, color: _secondary(ctx)),
                    ),
                    const SizedBox(height: 16),
                    if (localErr != null) _err(localErr!),
                    if (!otpPhase) ...[
                      pwField(
                        curCtrl,
                        'Current Password',
                        obsCur,
                        () => set(() => obsCur = !obsCur),
                      ),
                      const SizedBox(height: 12),
                      pwField(
                        newCtrl,
                        'New Password',
                        obsNew,
                        () => set(() => obsNew = !obsNew),
                      ),
                      const SizedBox(height: 12),
                      pwField(
                        confCtrl,
                        'Confirm New Password',
                        obsNew,
                        () => set(() => obsNew = !obsNew),
                      ),
                    ] else ...[
                      _label(ctx, 'Verification Code'),
                      const SizedBox(height: 10),
                      OtpDigitInput(
                        controller: otpCtrl,
                        autoFocus: true,
                        onCompleted: (v) {
                          set(() => localErr = null);
                        },
                      ),
                    ],
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: BorderSide(color: _border(ctx)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  GameRadius.lg,
                                ),
                              ),
                            ),
                            onPressed: submitting
                                ? null
                                : () => Navigator.pop(ctx),
                            child: Text(
                              'Cancel',
                              style: TextStyle(
                                color: _secondary(ctx),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: GameTheme.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  GameRadius.lg,
                                ),
                              ),
                              elevation: 0,
                            ),
                            onPressed: submitting
                                ? null
                                : () async {
                                    if (!otpPhase) {
                                      final c = curCtrl.text,
                                          n = newCtrl.text,
                                          p = confCtrl.text;
                                      if (c.isEmpty || n.isEmpty) {
                                        set(
                                          () => localErr = 'Please fill in all password fields',
                                        );
                                        return;
                                      }
                                      final ce =
                                          AuthNotifier.validatePasswordComplexity(
                                            n,
                                          );
                                      if (ce != null) {
                                        set(() => localErr = ce);
                                        return;
                                      }
                                      if (n != p) {
                                        set(
                                          () => localErr =
                                              'New passwords do not match',
                                        );
                                        return;
                                      }
                                      set(() {
                                        submitting = true;
                                        localErr = null;
                                      });
                                      final sent = await ref
                                          .read(authProvider.notifier)
                                          .generatePasswordChangeOtp(
                                            currentPassword: c,
                                            newPassword: n,
                                          );
                                      if (!ctx.mounted) return;
                                      if (sent) {
                                        set(() {
                                          submitting = false;
                                          otpPhase = true;
                                          localErr = null;
                                        });
                                      } else {
                                        final e =
                                            ref
                                                .read(authProvider)
                                                .errorMessage ??
                                            'Password verification failed';
                                        set(() {
                                          submitting = false;
                                          localErr = e;
                                        });
                                      }
                                    } else {
                                      final code = otpCtrl.text.trim();
                                      if (code.length != 6) {
                                        set(
                                          () => localErr = 'Please enter the 6-digit verification code',
                                        );
                                        return;
                                      }
                                      set(() {
                                        submitting = true;
                                        localErr = null;
                                      });
                                      final ok = await ref
                                          .read(authProvider.notifier)
                                          .verifyOtpAndChangePassword(code);
                                      if (!ctx.mounted) return;
                                      if (ok) {
                                        Navigator.pop(ctx);
                                        if (mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    'Password updated successfully.',
                                                  ),
                                                ),
                                              );
                                        }
                                      } else {
                                        final e =
                                            ref
                                                .read(authProvider)
                                                .errorMessage ??
                                            'Verification code invalid';
                                        set(() {
                                          submitting = false;
                                          localErr = e;
                                        });
                                      }
                                    }
                                  },
                            child: submitting
                                ? SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    otpPhase
                                        ? 'Confirm & Update'
                                        : 'Send Verification Code',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── Sign Out Confirmation ────────────────────────────────────────────
  void _showSignOutDialog() {
    _showSmoothSheet(
      isScrollControlled: false,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: _card(ctx),
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(GameRadius.xxl),
          ),
          border: Border.all(color: _border(ctx)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _handleBar(ctx),
            _title(ctx, 'Sign Out'),
            const SizedBox(height: 8),
            Text(
              'Are you sure you want to sign out? Your habits and pet progress remain safely stored in the cloud.',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: _secondary(ctx),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: _border(ctx)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(GameRadius.lg),
                      ),
                    ),
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        color: _secondary(ctx),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: GameTheme.accentRuby,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(GameRadius.lg),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await ref.read(authProvider.notifier).signOut();
                      if (!mounted) return;
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Signed out successfully.'),
                        ),
                      );
                    },
                    child: const Text(
                      'Sign Out',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── Delete Account Sheet ─────────────────────────────────────────────
  void _showDeleteAccountDialog() {
    final otpCtrl = TextEditingController();
    String? localErr;
    bool submitting = false;
    bool otpPhase = false;

    _showSmoothSheet(
      builder: (ctx) => StatefulBuilder(
        builder: (dc, set) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: _card(ctx),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(GameRadius.xxl),
                ),
                border: Border.all(color: _border(ctx)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _handleBar(ctx),
                    _title(
                      ctx,
                      otpPhase
                          ? 'Confirm Deletion Code'
                          : 'Delete Account & Data',
                      color: GameTheme.accentRuby,
                    ),
                    const SizedBox(height: 8),
                    if (localErr != null) _err(localErr!),
                    if (!otpPhase) ...[
                      Text(
                        'This action permanently erases your account, pet, streak history, and cloud rankings. This cannot be undone.',
                        style: TextStyle(
                          color: _secondary(ctx),
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'A 6-digit confirmation code will be sent to your registered email before deletion proceeds.',
                        style: TextStyle(color: _muted(ctx), fontSize: 12),
                      ),
                    ] else ...[
                      Text(
                        'A 6-digit deletion code has been sent to your email. Enter it below to permanently erase your account.',
                        style: TextStyle(
                          color: _secondary(ctx),
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      OtpDigitInput(
                        controller: otpCtrl,
                        autoFocus: true,
                        onCompleted: (v) {
                          set(() => localErr = null);
                        },
                      ),
                    ],
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: BorderSide(color: _border(ctx)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  GameRadius.lg,
                                ),
                              ),
                            ),
                            onPressed: submitting
                                ? null
                                : () => Navigator.pop(ctx),
                            child: Text(
                              'Cancel',
                              style: TextStyle(
                                color: _secondary(ctx),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: GameTheme.accentRuby,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  GameRadius.lg,
                                ),
                              ),
                              elevation: 0,
                            ),
                            onPressed: submitting
                                ? null
                                : () async {
                                    if (!otpPhase) {
                                      set(() {
                                        submitting = true;
                                        localErr = null;
                                      });
                                      final sent = await ref
                                          .read(authProvider.notifier)
                                          .generateDeleteAccountOtp();
                                      if (!ctx.mounted) return;
                                      if (sent) {
                                        set(() {
                                          submitting = false;
                                          otpPhase = true;
                                          localErr = null;
                                        });
                                      } else {
                                        final e =
                                            ref
                                                .read(authProvider)
                                                .errorMessage ??
                                            'Failed to send deletion code';
                                        set(() {
                                          submitting = false;
                                          localErr = e;
                                        });
                                      }
                                    } else {
                                      final code = otpCtrl.text.trim();
                                      if (code.length != 6) {
                                        set(
                                          () => localErr = 'Please enter the 6-digit verification code',
                                        );
                                        return;
                                      }
                                      set(() {
                                        submitting = true;
                                        localErr = null;
                                      });
                                      final ok = await ref
                                          .read(authProvider.notifier)
                                          .verifyOtpAndDeleteAccount(code);
                                      if (!ctx.mounted) return;
                                      if (ok) {
                                        Navigator.pop(ctx);
                                        if (!mounted) return;
                                        Navigator.of(context)
                                            .pushAndRemoveUntil(
                                              MaterialPageRoute(
                                                builder: (_) => const AuthPage(
                                                  isInitialAuth: true,
                                                ),
                                              ),
                                              (route) => false,
                                            );
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Account permanently deleted.',
                                            ),
                                          ),
                                        );
                                      } else {
                                        final e =
                                            ref
                                                .read(authProvider)
                                                .errorMessage ??
                                            'Invalid deletion code';
                                        set(() {
                                          submitting = false;
                                          localErr = e;
                                        });
                                      }
                                    }
                                  },
                            child: submitting
                                ? SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    otpPhase
                                        ? 'Erase Account Forever'
                                        : 'Send Deletion Code',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final profile = ref.watch(profileProvider);
    final isGuest = auth.isGuest;
    final isDark = _dark(context);
    final bd = _border(context);
    final tp = _primary(context);
    final ts = _secondary(context);
    final tm = _muted(context);

    final displayInitial =
        (isGuest
                ? 'G'
                : (auth.user?.displayName.isNotEmpty ?? false)
                ? auth.user!.displayName[0]
                : profile.effectiveDisplayName.isNotEmpty
                ? profile.effectiveDisplayName[0]
                : 'U')
            .toUpperCase();

    final userUid = auth.user?.id ?? profile.id;
    final shortUid = userUid.length > 12
        ? '${userUid.substring(0, 12)}...'
        : userUid;

    final mappedPreset = switch (profile.avatarPreset) {
      'panda' => 'leaf',
      'fox' => 'sun',
      'snow' || 'leopard' => 'moon',
      'bear' => 'mountain',
      _ => profile.avatarPreset,
    };

    return Scaffold(
      backgroundColor: GameTheme.canvasOf(isDark),
      appBar: AppBar(
        title: Text(
          'Account & security',
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: 19,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: tp,
          ),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: tp),
          tooltip: 'Back',
          onPressed: () {
            FeedbackService.lightTap();
            Navigator.pop(context);
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top Account Overview Card ─────────────────────────────────
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: GameTheme.surfaceOf(isDark),
                  borderRadius: BorderRadius.circular(GameRadius.lg),
                  border: Border.all(
                    color: GameTheme.borderOf(isDark),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  children: [
                    UserAvatarBadge(
                      presetId: mappedPreset,
                      size: 50,
                      fallbackInitial: displayInitial,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.effectiveDisplayName.isNotEmpty
                                ? profile.effectiveDisplayName
                                : (isGuest
                                      ? 'Guest session'
                                      : 'Pawkets adventurer'),
                            style: TextStyle(
                              fontFamily: GameTextStyles.displayFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: tp,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isGuest
                                ? 'Offline session'
                                : (auth.user?.email.isNotEmpty ?? false
                                      ? auth.user!.email
                                      : 'Secured account'),
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 12.5,
                              color: ts,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: isGuest
                                      ? GameTheme.amberText(isDark)
                                      : GameTheme.primaryOf(isDark),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  isGuest
                                      ? 'Local storage only'
                                      : 'Cloud sync active',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: GameTextStyles.bodyFamily,
                                    fontSize: 11.5,
                                    color: ts,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (isGuest)
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 92),
                        child: OutlinedButton(
                          onPressed: _promptLinkAccount,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: GameTheme.primaryOf(isDark),
                            side: BorderSide(
                              color: GameTheme.primaryOf(isDark)
                                  .withValues(alpha: 0.5),
                              width: 0.8,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                GameRadius.md,
                              ),
                            ),
                          ),
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Sign in',
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Section 1: Profile & Identity ─────────────────────────────
              _buildInsetGroup(
                title: 'Profile & identity',
                tm: tm,
                isDark: isDark,
                children: [
                  _tile(
                    icon: PawketsIconType.badge,
                    title: 'Display name',
                    subtitle: profile.effectiveDisplayName.isNotEmpty
                        ? profile.effectiveDisplayName
                        : 'Tap to set display name',
                    trailing: Text(
                      'Edit',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: GameTheme.primaryOf(isDark),
                      ),
                    ),
                    tp: tp,
                    ts: ts,
                    tm: tm,
                    onTap: () => _showEditDisplayNameDialog(
                      profile.effectiveDisplayName,
                    ),
                  ),
                  Divider(color: bd, height: 1, indent: 50, endIndent: 0),
                  _tile(
                    icon: PawketsIconType.mail,
                    title: 'Username',
                    subtitle: '@${profile.username}',
                    trailing: Text(
                      'Edit',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: GameTheme.primaryOf(isDark),
                      ),
                    ),
                    tp: tp,
                    ts: ts,
                    tm: tm,
                    onTap: () => _showEditUsernameDialog(profile.username),
                  ),
                  Divider(color: bd, height: 1, indent: 50, endIndent: 0),
                  _tile(
                    icon: PawketsIconType.mail,
                    title: 'Account email',
                    subtitle: isGuest
                        ? 'No email linked'
                        : (auth.user?.email.isNotEmpty ?? false
                              ? auth.user!.email
                              : 'Unspecified'),
                    trailing: isGuest
                        ? Text(
                            'Unlinked',
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 12,
                              color: tm,
                            ),
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_outline_rounded,
                                size: 14,
                                color: GameTheme.primaryOf(isDark),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Verified',
                                style: TextStyle(
                                  fontFamily: GameTextStyles.bodyFamily,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: GameTheme.primaryOf(isDark),
                                ),
                              ),
                            ],
                          ),
                    tp: tp,
                    ts: ts,
                    tm: tm,
                    onTap: isGuest ? _promptLinkAccount : () {},
                  ),
                  Divider(color: bd, height: 1, indent: 50, endIndent: 0),
                  _tile(
                    icon: PawketsIconType.fingerprint,
                    title: 'Account ID',
                    subtitle: shortUid,
                    trailing: Icon(Icons.copy_rounded, size: 16, color: ts),
                    tp: tp,
                    ts: ts,
                    tm: tm,
                    onTap: () => _copyUserId(userUid),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // ── Section 2: Security ──────────────────────────────────────
              _buildInsetGroup(
                title: 'Security',
                tm: tm,
                isDark: isDark,
                children: [
                  _tile(
                    icon: PawketsIconType.lock,
                    title: 'Change password',
                    subtitle: isGuest ? 'Sign in to set a password' : null,
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: tm,
                    ),
                    tp: tp,
                    ts: ts,
                    tm: tm,
                    onTap: isGuest
                        ? _promptLinkAccount
                        : _showChangePasswordDialog,
                  ),
                  Divider(color: bd, height: 1, indent: 62, endIndent: 0),
                  _tile(
                    icon: PawketsIconType.shield,
                    title: 'Email OTP verification',
                    trailing: Text(
                      'Enabled',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: GameTheme.primaryOf(isDark),
                      ),
                    ),
                    tp: tp,
                    ts: ts,
                    tm: tm,
                    onTap: () {},
                  ),
                  Divider(color: bd, height: 1, indent: 62, endIndent: 0),
                  _tile(
                    icon: PawketsIconType.cloud,
                    title: 'Cloud sync',
                    trailing: Text(
                      isGuest ? 'Local only' : 'Synced',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isGuest
                            ? GameTheme.amberText(isDark)
                            : GameTheme.primaryOf(isDark),
                      ),
                    ),
                    tp: tp,
                    ts: ts,
                    tm: tm,
                    onTap: () {},
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // ── Section 3: Data & Session ─────────────────────────────────
              _buildInsetGroup(
                title: 'Data & session',
                tm: tm,
                isDark: isDark,
                children: [
                  _tile(
                    icon: PawketsIconType.backup,
                    title: 'Export JSON backup',
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: tm,
                    ),
                    tp: tp,
                    ts: ts,
                    tm: tm,
                    onTap: _handleExportData,
                  ),
                  if (!isGuest) ...[
                    Divider(color: bd, height: 1, indent: 62, endIndent: 0),
                    _tile(
                      icon: PawketsIconType.logout,
                      title: 'Sign out',
                      titleColor: ts,
                      iconColor: ts,
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: tm,
                      ),
                      tp: tp,
                      ts: ts,
                      tm: tm,
                      onTap: _showSignOutDialog,
                    ),
                  ],
                  Divider(color: bd, height: 1, indent: 62, endIndent: 0),
                  _tile(
                    icon: PawketsIconType.delete,
                    title: 'Delete account',
                    titleColor: GameTheme.accentRuby,
                    iconColor: GameTheme.accentRuby,
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: GameTheme.accentRuby.withValues(alpha: 0.6),
                    ),
                    tp: tp,
                    ts: ts,
                    tm: tm,
                    onTap: _showDeleteAccountDialog,
                  ),
                ],
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  void _promptLinkAccount() {
    FeedbackService.lightTap();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AuthPage()),
    );
  }

  void _copyUserId(String uid) {
    Clipboard.setData(ClipboardData(text: uid));
    FeedbackService.lightTap();
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('Account ID copied to clipboard.'),
            duration: Duration(seconds: 2),
          ),
        );
    }
  }

  Widget _buildInsetGroup({
    required String title,
    required Color tm,
    required bool isDark,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: tm,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: GameTheme.surfaceOf(isDark),
            borderRadius: BorderRadius.circular(GameRadius.lg),
            border: Border.all(color: GameTheme.borderOf(isDark), width: 0.8),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _tile({
    required dynamic icon,
    required String title,
    String? subtitle,
    Color? titleColor,
    Color? iconColor,
    Widget? trailing,
    required Color tp,
    required Color ts,
    required Color tm,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: () {
        FeedbackService.lightTap();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: iconColor != null
                    ? iconColor.withValues(alpha: 0.10)
                    : _surface(context),
                borderRadius: BorderRadius.circular(GameRadius.sm),
              ),
              child: Center(
                child: icon is PawketsIconType
                    ? PawketsIcon(type: icon, size: 18, color: iconColor ?? ts)
                    : Icon(icon as IconData, size: 18, color: iconColor ?? ts),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: titleColor ?? tp,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 12,
                        color: ts,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              // At large text scales, let long trailing labels ellipsize
              // instead of forcing the row past the screen width.
              if (MediaQuery.textScalerOf(context).scale(16) / 16 >= 1.4)
                Flexible(child: trailing)
              else
                trailing,
            ] else
              Icon(Icons.chevron_right_rounded, size: 20, color: tm),
          ],
        ),
      ),
    );
  }
}
