import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pet_provider.dart';
import '../../services/feedback_service.dart';
import '../widgets/otp_digit_input.dart';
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(GameRadius.lg),
        borderSide: BorderSide(color: b),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(GameRadius.lg),
        borderSide: BorderSide(color: error != null ? GameTheme.accentRuby : b),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(GameRadius.lg),
        borderSide: BorderSide(
          color: error != null ? GameTheme.accentRuby : GameTheme.primary,
          width: 1.5,
        ),
      ),
      suffixIcon: suffix,
    );
  }

  Widget _handleBar(BuildContext c) => Center(
    child: Container(
      width: 36,
      height: 4,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: _muted(c).withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );

  Widget _err(String msg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    margin: const EdgeInsets.only(bottom: 14),
    decoration: BoxDecoration(
      color: GameTheme.accentRuby.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(GameRadius.sm),
      border: Border.all(color: GameTheme.accentRuby.withValues(alpha: 0.3)),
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
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _title(BuildContext c, String t, {Color? color}) => Text(
    t,
    style: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w800,
      color: color ?? _primary(c),
    ),
  );
  Widget _label(BuildContext c, String t) => Text(
    t,
    style: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: _secondary(c),
    ),
  );

  // ─── Edit Username Sheet ──────────────────────────────────────────────
  void _showEditUsernameDialog(String current) {
    final ctrl = TextEditingController(text: current);
    String? err;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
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
          );
        },
      ),
    );
  }

  // ─── Edit Display Name Sheet ──────────────────────────────────────────
  void _showEditDisplayNameDialog(String current) {
    final ctrl = TextEditingController(text: current);
    String? err;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (dc, set) {
          void submit() {
            final t = ctrl.text.trim();
            if (t.isEmpty) {
              set(() => err = 'Display name cannot be empty');
              return;
            }
            ref.read(profileProvider.notifier).updateProfileDetails(displayName: t);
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

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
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
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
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

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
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

    final displayInitial = (isGuest
            ? 'G'
            : (auth.user?.displayName.isNotEmpty ?? false)
                ? auth.user!.displayName[0]
                : profile.effectiveDisplayName.isNotEmpty
                    ? profile.effectiveDisplayName[0]
                    : 'U')
        .toUpperCase();

    final userUid = auth.user?.id ?? profile.id;
    final shortUid =
        userUid.length > 12 ? '${userUid.substring(0, 12)}...' : userUid;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Account & Security',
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
              // ── Top Account Overview Card ─────────────────────────────────
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: isDark ? GameTheme.darkSurfaceCard : Colors.white,
                  borderRadius: BorderRadius.circular(GameRadius.lg),
                  border: Border.all(
                    color: isDark
                        ? GameTheme.darkSurfaceBorder
                        : GameTheme.surfaceBorder,
                    width: 0.8,
                  ),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: GameTheme.primary.withValues(
                        alpha: 0.15,
                      ),
                      child: Text(
                        displayInitial,
                        style: TextStyle(
                          fontFamily: GameTextStyles.displayFamily,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? GameTheme.primaryLight
                              : GameTheme.primaryDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  profile.effectiveDisplayName.isNotEmpty
                                      ? profile.effectiveDisplayName
                                      : (isGuest
                                          ? 'Guest Session'
                                          : 'Pawkets Adventurer'),
                                  style: TextStyle(
                                    fontFamily: GameTextStyles.displayFamily,
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w700,
                                    color: tp,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: isGuest
                                      ? GameTheme.accentAmber.withValues(
                                          alpha: 0.15,
                                        )
                                      : GameTheme.accentMint.withValues(
                                          alpha: 0.15,
                                        ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  isGuest ? 'Guest' : 'Cloud Sync',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: isGuest
                                        ? GameTheme.accentAmber
                                        : GameTheme.accentMint,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            isGuest
                                ? 'Offline / Local storage'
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
                        ],
                      ),
                    ),
                    if (isGuest)
                      TextButton(
                        onPressed: _promptLinkAccount,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          backgroundColor: GameTheme.primary.withValues(
                            alpha: 0.1,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(GameRadius.md),
                          ),
                        ),
                        child: Text(
                          'Link',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? GameTheme.primaryLight
                                : GameTheme.primary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // ── Section 1: PROFILE & IDENTITY ─────────────────────────────
              _buildInsetGroup(
                title: 'PROFILE & IDENTITY',
                tm: tm,
                isDark: isDark,
                children: [
                  _tile(
                    icon: Icons.badge_outlined,
                    title: 'Display Name',
                    subtitle: profile.effectiveDisplayName.isNotEmpty
                        ? profile.effectiveDisplayName
                        : 'Tap to set display name',
                    trailing: Text(
                      'Edit',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? GameTheme.primaryLight
                            : GameTheme.primary,
                      ),
                    ),
                    tp: tp,
                    ts: ts,
                    tm: tm,
                    onTap: () => _showEditDisplayNameDialog(
                      profile.effectiveDisplayName,
                    ),
                  ),
                  Divider(color: bd, height: 1, indent: 64, endIndent: 16),
                  _tile(
                    icon: Icons.alternate_email_rounded,
                    title: 'Username',
                    subtitle: '@${profile.username}',
                    trailing: Text(
                      'Edit',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? GameTheme.primaryLight
                            : GameTheme.primary,
                      ),
                    ),
                    tp: tp,
                    ts: ts,
                    tm: tm,
                    onTap: () => _showEditUsernameDialog(profile.username),
                  ),
                  Divider(color: bd, height: 1, indent: 64, endIndent: 16),
                  _tile(
                    icon: Icons.email_outlined,
                    title: 'Account Email',
                    subtitle: isGuest
                        ? 'No email linked'
                        : (auth.user?.email.isNotEmpty ?? false
                            ? auth.user!.email
                            : 'Unspecified'),
                    trailing: isGuest
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: GameTheme.accentAmber.withValues(
                                alpha: 0.15,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'Unlinked',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: GameTheme.accentAmber,
                              ),
                            ),
                          )
                        : Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: GameTheme.accentMint.withValues(
                                alpha: 0.15,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 12,
                                  color: GameTheme.accentMint,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Verified',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: GameTheme.accentMint,
                                  ),
                                ),
                              ],
                            ),
                          ),
                    tp: tp,
                    ts: ts,
                    tm: tm,
                    onTap: isGuest ? _promptLinkAccount : () {},
                  ),
                  Divider(color: bd, height: 1, indent: 64, endIndent: 16),
                  _tile(
                    icon: Icons.fingerprint_rounded,
                    title: 'Account UID',
                    subtitle: shortUid,
                    trailing: const Icon(
                      Icons.copy_rounded,
                      size: 16,
                      color: Color(0xFF9CA3AF),
                    ),
                    tp: tp,
                    ts: ts,
                    tm: tm,
                    onTap: () => _copyUserId(userUid),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // ── Section 2: SECURITY & PROTECTION ──────────────────────────
              _buildInsetGroup(
                title: 'SECURITY & PROTECTION',
                tm: tm,
                isDark: isDark,
                children: [
                  _tile(
                    icon: Icons.lock_reset_rounded,
                    title: 'Password Management',
                    subtitle: isGuest
                        ? 'Sign up or link account to set password'
                        : 'Change account password',
                    tp: tp,
                    ts: ts,
                    tm: tm,
                    onTap: isGuest
                        ? _promptLinkAccount
                        : _showChangePasswordDialog,
                  ),
                  Divider(color: bd, height: 1, indent: 64, endIndent: 16),
                  _tile(
                    icon: Icons.verified_user_outlined,
                    title: 'Security Verification',
                    subtitle: (!isGuest && (auth.user?.isOtpVerified ?? false))
                        ? 'Email OTP verification active'
                        : 'Cloud OTP verification enabled',
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: GameTheme.accentMint.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'Active',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: GameTheme.accentMint,
                        ),
                      ),
                    ),
                    tp: tp,
                    ts: ts,
                    tm: tm,
                    onTap: () {},
                  ),
                  Divider(color: bd, height: 1, indent: 64, endIndent: 16),
                  _tile(
                    icon: Icons.cloud_done_outlined,
                    title: 'Cloud Vault Status',
                    subtitle: isGuest
                        ? 'Local storage only'
                        : 'Encrypted cloud vault sync active',
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isGuest
                            ? GameTheme.accentAmber.withValues(alpha: 0.15)
                            : GameTheme.accentMint.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        isGuest ? 'Local' : 'Secure',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isGuest
                              ? GameTheme.accentAmber
                              : GameTheme.accentMint,
                        ),
                      ),
                    ),
                    tp: tp,
                    ts: ts,
                    tm: tm,
                    onTap: () {},
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // ── Section 3: DATA & BACKUP ──────────────────────────────────
              _buildInsetGroup(
                title: 'DATA & BACKUP',
                tm: tm,
                isDark: isDark,
                children: [
                  _tile(
                    icon: Icons.file_download_outlined,
                    title: 'Export Sanctuary Backup',
                    subtitle: 'Copy complete habits and pet data to clipboard',
                    trailing: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: Color(0xFF9CA3AF),
                    ),
                    tp: tp,
                    ts: ts,
                    tm: tm,
                    onTap: _handleExportData,
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // ── Section 4: SESSION & DANGER ZONE ──────────────────────────
              _buildInsetGroup(
                title: 'SESSION & DANGER ZONE',
                tm: tm,
                isDark: isDark,
                children: [
                  if (!isGuest) ...[
                    _tile(
                      icon: Icons.logout_rounded,
                      title: 'Sign Out',
                      subtitle: 'Sign out from this device',
                      titleColor: tm,
                      iconColor: tm,
                      tp: tp,
                      ts: ts,
                      tm: tm,
                      onTap: _showSignOutDialog,
                    ),
                    Divider(color: bd, height: 1, indent: 64, endIndent: 16),
                  ],
                  _tile(
                    icon: Icons.delete_forever_rounded,
                    title: 'Delete Account',
                    subtitle: 'Permanently remove account and cloud progress',
                    titleColor: GameTheme.accentRuby,
                    iconColor: GameTheme.accentRuby,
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
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.05,
              color: tm,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: isDark ? GameTheme.darkSurfaceCard : Colors.white,
            borderRadius: BorderRadius.circular(GameRadius.lg),
            border: Border.all(
              color: isDark
                  ? GameTheme.darkSurfaceBorder
                  : GameTheme.surfaceBorder,
              width: 0.8,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _tile({
    required IconData icon,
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
    final isDark = _dark(context);
    return InkWell(
      onTap: () {
        FeedbackService.lightTap();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: (iconColor ?? GameTheme.primary).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(GameRadius.sm),
              ),
              child: Icon(
                icon,
                size: 19,
                color:
                    iconColor ??
                    (isDark ? GameTheme.primaryLight : GameTheme.primary),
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
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: titleColor ?? tp,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 12.5,
                        color: tm,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing,
            ] else
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: Color(0xFF9CA3AF),
              ),
          ],
        ),
      ),
    );
  }
}
