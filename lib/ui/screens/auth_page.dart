import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/theme/game_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/app_providers.dart';
import 'main_navigation_screen.dart';
import 'onboarding_flow.dart';
import 'privacy_policy_page.dart';
import 'terms_of_service_page.dart';
import '../widgets/pawkets_brand_logo.dart';
import '../widgets/google_logo.dart';
import '../widgets/pawkets_button.dart';
import '../widgets/otp_digit_input.dart';
import '../../services/feedback_service.dart';

class AuthPage extends ConsumerStatefulWidget {
  final bool isInitialAuth;
  final bool initialSignUp;
  const AuthPage({
    super.key,
    this.isInitialAuth = false,
    this.initialSignUp = false,
  });

  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage> {
  late bool _isSignUp;
  bool _acceptedPolicy = false;
  bool _awaitingOtp = false;
  bool _isGoogleSigningIn = false;
  static bool _isGoogleSignInInitialized = false;

  late final TextEditingController _nameCtl;
  late final TextEditingController _emailCtl;
  late final TextEditingController _passwordCtl;
  late final TextEditingController _confirmCtl;
  late final TextEditingController _otpCtl;

  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  String? _otpError;

  @override
  void initState() {
    super.initState();
    _isSignUp = widget.initialSignUp;
    _nameCtl = TextEditingController();
    _emailCtl = TextEditingController();
    _passwordCtl = TextEditingController();
    _confirmCtl = TextEditingController();
    _otpCtl = TextEditingController();
  }

  @override
  void dispose() {
    _nameCtl.dispose();
    _emailCtl.dispose();
    _passwordCtl.dispose();
    _confirmCtl.dispose();
    _otpCtl.dispose();
    super.dispose();
  }

  void _clearFieldErrors() {
    setState(() {
      _nameError = null;
      _emailError = null;
      _passwordError = null;
      _confirmError = null;
    });
  }

  Future<void> _submit() async {
    final name = _nameCtl.text.trim();
    final email = _emailCtl.text.trim();
    final password = _passwordCtl.text;
    final confirm = _confirmCtl.text;

    setState(() {
      _nameError = (_isSignUp && name.isEmpty) ? 'Name is required' : null;
      _emailError = email.isEmpty ? 'Email is required' : null;
      if (email.isNotEmpty && AuthNotifier.isDisposableEmail(email)) {
        _emailError = 'Disposable or temporary email addresses are not allowed';
      }
      _passwordError = password.isEmpty ? 'Password is required' : null;
      if (_isSignUp && password.isNotEmpty) {
        final err = AuthNotifier.validatePasswordComplexity(password);
        if (err != null) _passwordError = err;
      }
      if (_isSignUp) {
        _confirmError = confirm.isEmpty
            ? 'Please confirm your password'
            : (confirm != password ? 'Passwords do not match' : null);
      } else {
        _confirmError = null;
      }
    });

    if (_nameError != null ||
        _emailError != null ||
        _passwordError != null ||
        _confirmError != null) {
      return;
    }

    if (_isSignUp && !_acceptedPolicy) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please accept the Terms of Service & Privacy Policy to continue.',
          ),
        ),
      );
      return;
    }

    final notifier = ref.read(authProvider.notifier);

    if (_isSignUp) {
      final sent = await notifier.generateRegistrationOtp(
        email: email,
        password: password,
        name: name,
        acceptedPrivacyPolicy: _acceptedPolicy,
      );
      if (sent && mounted) {
        setState(() {
          _awaitingOtp = true;
          _otpError = null;
          _otpCtl.clear();
        });
      }
    } else {
      final success = await notifier.signInWithEmail(email, password);
      if (success && mounted) {
        _navigateToApp();
      }
    }
  }

  Future<void> _verifyOtp() async {
    final code = _otpCtl.text.trim();
    if (code.length != 6) {
      setState(() => _otpError = 'Enter the 6-digit verification code');
      return;
    }
    final success = await ref
        .read(authProvider.notifier)
        .verifyOtpAndCompleteSignUp(code);
    if (success && mounted) {
      _navigateToApp();
    }
  }

  Future<void> _initGoogleSignIn() async {
    if (_isGoogleSignInInitialized) return;
    try {
      await GoogleSignIn.instance.initialize(
        clientId: kIsWeb
            ? '560859214879-2nfs8s8bbk24v668v10b4npijbuf5ol2.apps.googleusercontent.com'
            : null,
        serverClientId: '560859214879-2nfs8s8bbk24v668v10b4npijbuf5ol2.apps.googleusercontent.com',
      );
      _isGoogleSignInInitialized = true;
    } catch (e) {
      debugPrint('Google Sign In initialization error: $e');
    }
  }

  Future<void> _handleGoogleSignIn() async {
    if (_isGoogleSigningIn) return;
    final supported =
        kIsWeb ||
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    if (!supported) {
      _showUnavailableSnackBar();
      return;
    }
    setState(() => _isGoogleSigningIn = true);
    try {
      await _initGoogleSignIn();
      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        if (mounted) _showUnavailableSnackBar();
        return;
      }
      final account = await GoogleSignIn.instance.authenticate();
      final success = await ref
          .read(authProvider.notifier)
          .signInWithGoogle(
            googleEmail: account.email,
            googleDisplayName: account.displayName ?? 'User',
          );
      if (success && mounted) _navigateToApp();
    } on GoogleSignInException catch (e) {
      if (!mounted || e.code == GoogleSignInExceptionCode.canceled) return;
      _showUnavailableSnackBar();
    } catch (e) {
      debugPrint('Unhandled Google Sign In exception: $e');
      if (mounted) _showUnavailableSnackBar();
    } finally {
      if (mounted) setState(() => _isGoogleSigningIn = false);
    }
  }

  void _showUnavailableSnackBar() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Google Sign-In is not available right now. Please try again.',
        ),
      ),
    );
  }

  void _navigateToApp() {
    FeedbackService.levelUp();
    if (widget.isInitialAuth) {
      ref.read(storageServiceProvider).saveHasSelectedStarterPet(true);
      ref.read(storageServiceProvider).saveHasSeenTutorial(true);
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const MainNavigationScreen(initialIndex: 0),
        ),
        (route) => false,
      );
    } else {
      Navigator.pop(context);
    }
  }

  // ── Theme helpers ──────────────────────────────────────────────────────

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _surface => _isDark ? GameTheme.darkSurfaceCard : GameTheme.surface;
  Color get _surfaceRaised =>
      _isDark ? GameTheme.darkSurfaceElevated : GameTheme.surfaceRaised;
  Color get _border =>
      _isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder;
  Color get _textPri =>
      _isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
  Color get _textSec =>
      _isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;
  Color get _textMut =>
      _isDark ? GameTheme.darkTextMuted : GameTheme.lightTextMuted;

  InputDecoration _fieldDeco({
    required String label,
    String? error,
    Widget? suffix,
  }) {
    final hasError = error != null;
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        fontFamily: GameTextStyles.bodyFamily,
        fontSize: 14,
        color: hasError ? GameTheme.accentRuby : _textMut,
      ),
      floatingLabelStyle: TextStyle(
        fontFamily: GameTextStyles.bodyFamily,
        color: hasError ? GameTheme.accentRuby : GameTheme.primary,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
      ),
      floatingLabelBehavior: FloatingLabelBehavior.auto,
      suffixIcon: suffix,
      errorText: error,
      errorMaxLines: 2,
    filled: true,
    fillColor: _isDark ? GameTheme.darkSurfaceCard : Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(GameRadius.md),
      borderSide: BorderSide(color: _border, width: 0.8),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(GameRadius.md),
      borderSide: BorderSide(
        color: hasError ? GameTheme.accent : _border,
        width: 0.8,
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(GameRadius.md),
      borderSide: BorderSide(
        color: hasError ? GameTheme.accent : GameTheme.primary,
        width: 1.5,
      ),
    ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: _isDark ? GameTheme.darkBackground : GameTheme.canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTopBar(),
              const SizedBox(height: 20),

              // Hero Identity — larger, more breathing room
              Center(
                child: Column(
                  children: [
                    const PawketsBrandLogo(size: 64),
                    const SizedBox(height: 20),
                    Text(
                      _isSignUp ? 'Create Account' : 'Welcome Back',
                      style: GameTextStyles.h1.copyWith(
                        color: _textPri,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Build habits, grow your pet',
                      style: TextStyle(
                        fontSize: 14,
                        fontFamily: GameTextStyles.bodyFamily,
                        color: _textSec,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              if (_awaitingOtp)
                _buildOtpView(authState)
              else ...[
                // Minimal typographic switcher
                _buildTypographicSwitcher(),
                const SizedBox(height: 16),

                // Form Fields
                _buildForm(authState),
                const SizedBox(height: 12),

                // Sleek Divider
                _buildDivider(),
                const SizedBox(height: 12),

                // Google Sign In Button
                _buildGoogleBtn(authState),
                const SizedBox(height: 14),

                // Continue as Guest
                _buildGuestBtn(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          tooltip: 'Back',
          onPressed: () {
            if (widget.isInitialAuth) {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const OnboardingFlow()),
              );
            } else {
              Navigator.pop(context);
            }
          },
        ),
        if (widget.isInitialAuth)
          TextButton(
            onPressed: () async {
              FeedbackService.levelUp();
              await ref.read(authProvider.notifier).continueAsGuest();
              ref.read(storageServiceProvider).saveHasSelectedStarterPet(true);
              ref.read(storageServiceProvider).saveHasSeenTutorial(true);
              if (mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) => const MainNavigationScreen(initialIndex: 0),
                  ),
                  (route) => false,
                );
              }
            },
            child: Text(
              'Skip as Guest',
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _isDark ? GameTheme.primaryLight : GameTheme.primary,
              ),
            ),
          ),
      ],
    );
  }

  void _switchTab(bool signUp) {
    if (_isSignUp == signUp) return;
    FeedbackService.lightTap();
    _nameCtl.clear();
    _emailCtl.clear();
    _passwordCtl.clear();
    _confirmCtl.clear();
    setState(() {
      _isSignUp = signUp;
      _clearFieldErrors();
    });
  }

  Widget _buildTypographicSwitcher() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          _tabLink('Log In', !_isSignUp, () => _switchTab(false)),
          const SizedBox(width: 28),
          _tabLink('Sign Up', _isSignUp, () => _switchTab(true)),
        ],
      ),
    );
  }

  Widget _tabLink(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontFamily: GameTextStyles.bodyFamily,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              color: active ? _textPri : _textSec,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            height: 2,
            width: active ? 28 : 0,
            color: active ? GameTheme.primary : Colors.transparent,
          ),
        ],
      ),
    );
  }

  // ── Form Section ───────────────────────────────────────────────────────

  Widget _buildForm(AuthState authState) {
    final bool canSubmit = _isSignUp
        ? (_nameCtl.text.trim().isNotEmpty &&
            _emailCtl.text.trim().isNotEmpty &&
            _passwordCtl.text.isNotEmpty &&
            _confirmCtl.text.isNotEmpty &&
            _acceptedPolicy)
        : (_emailCtl.text.trim().isNotEmpty && _passwordCtl.text.isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_isSignUp) ...[
          TextField(
            controller: _nameCtl,
            textInputAction: TextInputAction.next,
            onChanged: (v) {
              setState(() {
                if (_nameError != null && v.trim().isNotEmpty) {
                  _nameError = null;
                }
              });
            },
            decoration: _fieldDeco(label: 'Full Name', error: _nameError),
          ),
          const SizedBox(height: 14),
        ],

        TextField(
          controller: _emailCtl,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          onChanged: (v) {
            setState(() {
              if (_emailError != null && v.trim().isNotEmpty) {
                _emailError = null;
              }
            });
          },
          decoration: _fieldDeco(label: 'Email Address', error: _emailError),
        ),
        const SizedBox(height: 14),

        TextField(
          controller: _passwordCtl,
          obscureText: _obscurePassword,
          textInputAction: _isSignUp
              ? TextInputAction.next
              : TextInputAction.done,
          onSubmitted: (_) {
            if (!_isSignUp && canSubmit) _submit();
          },
          onChanged: (v) {
            setState(() {
              if (_passwordError != null && v.isNotEmpty) _passwordError = null;
            });
          },
decoration: _fieldDeco(
              label: 'Password',
              error: _passwordError,
              suffix: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: _textMut,
                  size: 20,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                tooltip: 'Toggle password visibility',
              ),
            ),
          ),

          // Modern 4-segment linear password strength indicator
          if (_isSignUp) ...[
            const SizedBox(height: 8),
            _buildPasswordStrengthIndicator(),
            const SizedBox(height: 14),

            TextField(
              controller: _confirmCtl,
              obscureText: _obscureConfirm,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (canSubmit) _submit();
              },
              onChanged: (v) {
                setState(() {
                  if (_confirmError != null && v.isNotEmpty) {
                    _confirmError = null;
                  }
                });
              },
              decoration: _fieldDeco(
                label: 'Confirm Password',
                error: _confirmError,
                suffix: IconButton(
                  icon: Icon(
                    _obscureConfirm
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: _textMut,
                    size: 20,
                  ),
                  onPressed: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                  tooltip: 'Toggle password visibility',
                ),
              ),
            ),
          const SizedBox(height: 12),
          _buildPolicyRow(),
        ],

        const SizedBox(height: 20),

        // Primary Submit Action (wrapped in PawketsButton which provides ElevatedButton)
        Semantics(
          label: _isSignUp ? 'Create account' : 'Log in',
          button: true,
          child: PawketsButton(
            text: _isSignUp ? 'Create Account' : 'Log In',
            loading: authState.isLoading,
            onTap: canSubmit ? _submit : null,
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordStrengthIndicator() {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Text(
        _passwordError != null
            ? _passwordError!
            : 'At least 8 characters with letters, numbers, and symbols.',
        style: TextStyle(
          fontFamily: GameTextStyles.bodyFamily,
          fontSize: 12,
          color: _passwordError != null ? GameTheme.accent : _textSec,
        ),
      ),
    );
  }

  Widget _buildPolicyRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: 44, minWidth: 44),
          child: Checkbox(
            value: _acceptedPolicy,
            activeColor: GameTheme.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
            ),
            onChanged: (v) => setState(() => _acceptedPolicy = v ?? false),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'I agree to the ',
                style: TextStyle(
                  fontSize: 12.5,
                  fontFamily: GameTextStyles.bodyFamily,
                  color: _textSec,
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TermsOfServicePage()),
                ),
                child: const Text(
                  'Terms of Service',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontFamily: GameTextStyles.bodyFamily,
                    fontWeight: FontWeight.w700,
                    color: GameTheme.primary,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
              Text(
                ' and ',
                style: TextStyle(
                  fontSize: 12.5,
                  fontFamily: GameTextStyles.bodyFamily,
                  color: _textSec,
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PrivacyPolicyPage()),
                ),
                child: const Text(
                  'Privacy Policy',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontFamily: GameTextStyles.bodyFamily,
                    fontWeight: FontWeight.w700,
                    color: GameTheme.primary,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Row(
      children: [
        Expanded(child: Divider(color: _border, thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            'OR',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
              color: _textMut,
            ),
          ),
        ),
        Expanded(child: Divider(color: _border, thickness: 1)),
      ],
    );
  }

  Widget _buildGoogleBtn(AuthState authState) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: Semantics(
        label: 'Continue with Google',
        button: true,
        child: OutlinedButton(
          onPressed: (authState.isLoading || _isGoogleSigningIn)
              ? null
              : _handleGoogleSignIn,
          style: OutlinedButton.styleFrom(
            backgroundColor: _surface,
            side: BorderSide(color: _border),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(GameRadius.pill),
            ),
            elevation: 0,
          ),
          child: _isGoogleSigningIn
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: GameTheme.primary,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const GoogleLogo(size: 18),
                    const SizedBox(width: 10),
                    Text(
                      'Continue with Google',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        fontFamily: GameTextStyles.bodyFamily,
                        color: _textPri,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildGuestBtn() {
    if (!widget.isInitialAuth) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Center(
        child: TextButton(
          onPressed: () async {
            FeedbackService.levelUp();
            await ref.read(authProvider.notifier).continueAsGuest();
            ref.read(storageServiceProvider).saveHasSelectedStarterPet(true);
            ref.read(storageServiceProvider).saveHasSeenTutorial(true);
            if (mounted) {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(
                  builder: (_) => const MainNavigationScreen(initialIndex: 0),
                ),
                (route) => false,
              );
            }
          },
          child: Text(
            'Explore as Guest without account',
            style: TextStyle(
              fontSize: 13,
              fontFamily: GameTextStyles.bodyFamily,
              fontWeight: FontWeight.w600,
              color: _textMut,
            ),
          ),
        ),
      ),
    );
  }

  // ── OTP Verification Section ──────────────────────────────────────────

  Widget _buildOtpView(AuthState authState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: GameTheme.primary.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.mark_email_read_outlined,
            size: 36,
            color: GameTheme.primary,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Email Verification',
          style: GameTextStyles.h2.copyWith(color: _textPri),
        ),
        const SizedBox(height: 8),
        Text(
          'Enter the 6-digit code sent to ${_emailCtl.text.trim()}',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            fontFamily: GameTextStyles.bodyFamily,
            color: _textSec,
          ),
        ),

        const SizedBox(height: 24),
        OtpDigitInput(
          controller: _otpCtl,
          autoFocus: true,
          errorText: _otpError,
          onChanged: (_) {
            if (_otpError != null) setState(() => _otpError = null);
          },
          onCompleted: (_) => _verifyOtp(),
        ),
        const SizedBox(height: 24),
        PawketsButton(
          text: 'Verify & Create Account',
          loading: authState.isLoading,
          onTap: _verifyOtp,
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => setState(() => _awaitingOtp = false),
          style: TextButton.styleFrom(foregroundColor: _textSec),
          child: const Text(
            'Edit Registration Details',
            style: TextStyle(
              fontSize: 13,
              fontFamily: GameTextStyles.bodyFamily,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
