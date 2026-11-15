import 'dart:math' as math;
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
  bool _isSubmitting = false;
  bool _isGoogleSigningIn = false;
  bool _isGuestSigningIn = false;
  bool _keepSignedIn = true;
  static bool _isGoogleSignInInitialized = false;

  // Login Controllers & Focus Nodes
  late final TextEditingController _loginEmailCtl;
  late final TextEditingController _loginPasswordCtl;
  late final FocusNode _loginEmailFocus;
  late final FocusNode _loginPasswordFocus;

  // Sign Up Controllers & Focus Nodes (Separate to prevent focus attachment collisions)
  late final TextEditingController _signupNameCtl;
  late final TextEditingController _signupEmailCtl;
  late final TextEditingController _signupPasswordCtl;
  late final TextEditingController _signupConfirmCtl;
  late final FocusNode _signupNameFocus;
  late final FocusNode _signupEmailFocus;
  late final FocusNode _signupPasswordFocus;
  late final FocusNode _signupConfirmFocus;

  // OTP Controller
  late final TextEditingController _otpCtl;

  bool _obscureLoginPassword = true;
  bool _obscureSignupPassword = true;
  bool _obscureSignupConfirm = true;

  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  String? _otpError;

  @override
  void initState() {
    super.initState();
    _isSignUp = widget.initialSignUp;

    // Login Form
    _loginEmailCtl = TextEditingController();
    _loginPasswordCtl = TextEditingController();
    _loginEmailFocus = FocusNode()..addListener(_onLoginEmailFocusChange);
    _loginPasswordFocus = FocusNode()..addListener(_onLoginPasswordFocusChange);

    // Sign Up Form
    _signupNameCtl = TextEditingController();
    _signupEmailCtl = TextEditingController();
    _signupPasswordCtl = TextEditingController();
    _signupConfirmCtl = TextEditingController();
    _signupNameFocus = FocusNode()..addListener(_onSignupNameFocusChange);
    _signupEmailFocus = FocusNode()..addListener(_onSignupEmailFocusChange);
    _signupPasswordFocus = FocusNode()..addListener(_onSignupPasswordFocusChange);
    _signupConfirmFocus = FocusNode()..addListener(_onSignupConfirmFocusChange);

    // OTP
    _otpCtl = TextEditingController();
  }

  @override
  void dispose() {
    _loginEmailFocus.dispose();
    _loginPasswordFocus.dispose();
    _signupNameFocus.dispose();
    _signupEmailFocus.dispose();
    _signupPasswordFocus.dispose();
    _confirmFocusDispose();

    _loginEmailCtl.dispose();
    _loginPasswordCtl.dispose();
    _signupNameCtl.dispose();
    _signupEmailCtl.dispose();
    _signupPasswordCtl.dispose();
    _signupConfirmCtl.dispose();
    _otpCtl.dispose();
    super.dispose();
  }

  void _confirmFocusDispose() {
    _signupConfirmFocus.dispose();
  }

  void _onSignupNameFocusChange() {
    if (!_signupNameFocus.hasFocus && _isSignUp) {
      _validateSignupName();
    }
  }

  void _onLoginEmailFocusChange() {
    if (!_loginEmailFocus.hasFocus && !_isSignUp) {
      _validateLoginEmail();
    }
  }

  void _onSignupEmailFocusChange() {
    if (!_signupEmailFocus.hasFocus && _isSignUp) {
      _validateSignupEmail();
    }
  }

  void _onLoginPasswordFocusChange() {
    if (!_loginPasswordFocus.hasFocus && !_isSignUp) {
      _validateLoginPassword();
    }
  }

  void _onSignupPasswordFocusChange() {
    if (!_signupPasswordFocus.hasFocus && _isSignUp) {
      _validateSignupPassword();
    }
  }

  void _onSignupConfirmFocusChange() {
    if (!_signupConfirmFocus.hasFocus && _isSignUp) {
      _validateSignupConfirm();
    }
  }

  void _validateSignupName() {
    final name = _signupNameCtl.text.trim();
    setState(() {
      _nameError = name.isEmpty ? 'Name is required' : null;
    });
  }

  void _validateLoginEmail() {
    final email = _loginEmailCtl.text.trim();
    setState(() {
      if (email.isEmpty) {
        _emailError = 'Email is required';
      } else if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(email)) {
        _emailError = 'Please enter a valid email address';
      } else if (AuthNotifier.isDisposableEmail(email)) {
        _emailError = 'Disposable or temporary emails are not allowed';
      } else {
        _emailError = null;
      }
    });
  }

  void _validateSignupEmail() {
    final email = _signupEmailCtl.text.trim();
    setState(() {
      if (email.isEmpty) {
        _emailError = 'Email is required';
      } else if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(email)) {
        _emailError = 'Please enter a valid email address';
      } else if (AuthNotifier.isDisposableEmail(email)) {
        _emailError = 'Disposable or temporary emails are not allowed';
      } else {
        _emailError = null;
      }
    });
  }

  void _validateLoginPassword() {
    final password = _loginPasswordCtl.text;
    setState(() {
      _passwordError = password.isEmpty ? 'Password is required' : null;
    });
  }

  void _validateSignupPassword() {
    final password = _signupPasswordCtl.text;
    setState(() {
      if (password.isEmpty) {
        _passwordError = 'Password is required';
      } else {
        _passwordError = AuthNotifier.validatePasswordComplexity(password);
      }
    });
  }

  void _validateSignupConfirm() {
    final confirm = _signupConfirmCtl.text;
    final password = _signupPasswordCtl.text;
    setState(() {
      if (confirm.isEmpty) {
        _confirmError = 'Please confirm your password';
      } else if (confirm != password) {
        _confirmError = 'Passwords do not match';
      } else {
        _confirmError = null;
      }
    });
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
    if (_isSubmitting) return;

    if (_isSignUp) {
      _validateSignupName();
      _validateSignupEmail();
      _validateSignupPassword();
      _validateSignupConfirm();

      if (_nameError != null ||
          _emailError != null ||
          _passwordError != null ||
          _confirmError != null) {
        return;
      }

      if (!_acceptedPolicy) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              'Please agree to the Terms of Service & Privacy Policy to continue.',
            ),
          ),
        );
        return;
      }
    } else {
      _validateLoginEmail();
      _validateLoginPassword();
      if (_emailError != null || _passwordError != null) {
        return;
      }
    }

    setState(() => _isSubmitting = true);

    try {
      final notifier = ref.read(authProvider.notifier);

      if (_isSignUp) {
        final email = _signupEmailCtl.text.trim();
        final password = _signupPasswordCtl.text;
        final name = _signupNameCtl.text.trim();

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
        final email = _loginEmailCtl.text.trim();
        final password = _loginPasswordCtl.text;

        final success = await notifier.signInWithEmail(email, password);
        if (success && mounted) {
          _navigateToApp();
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _verifyOtp() async {
    final code = _otpCtl.text.trim();
    if (code.length != 6) {
      setState(() => _otpError = 'Enter the 6-digit verification code');
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      final success = await ref
          .read(authProvider.notifier)
          .verifyOtpAndCompleteSignUp(code);
      if (success && mounted) {
        _navigateToApp();
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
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
    if (_isGoogleSigningIn || _isSubmitting) return;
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
        behavior: SnackBarBehavior.floating,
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
    String? hint,
    Widget? prefix,
    Widget? suffix,
    String? error,
  }) {
    final hasError = error != null;
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        fontFamily: GameTextStyles.bodyFamily,
        fontSize: 13.5,
        color: hasError ? GameTheme.accentRuby : _textMut,
      ),
      floatingLabelStyle: TextStyle(
        fontFamily: GameTextStyles.bodyFamily,
        color: hasError ? GameTheme.accentRuby : GameTheme.primary,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        height: 1.1,
      ),
      floatingLabelBehavior: FloatingLabelBehavior.auto,
      hintText: hint,
      hintStyle: TextStyle(
        fontFamily: GameTextStyles.bodyFamily,
        fontSize: 13.5,
        color: _textMut,
      ),
      prefixIcon: prefix,
      suffixIcon: suffix,
      errorText: error,
      errorMaxLines: 2,
      filled: true,
      fillColor: _isDark ? const Color(0xFF1E2822) : const Color(0xFFF4F6F8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: _isDark ? const Color(0xFF26382E) : const Color(0xFFE5E7EB),
          width: 0.8,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: hasError
              ? GameTheme.accentRuby
              : (_isDark ? const Color(0xFF26382E) : const Color(0xFFE5E7EB)),
          width: 0.8,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: hasError ? GameTheme.accentRuby : GameTheme.primary,
          width: 1.5,
        ),
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final size = MediaQuery.of(context).size;
    final screenHeight = size.height;
    // Balanced header height to showcase rich artwork without pushing cards off screen
    final headerHeight = (screenHeight * 0.32).clamp(210.0, 270.0);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      backgroundColor: _isDark ? const Color(0xFF161E1A) : Colors.white,
      body: Stack(
        children: [
          // 1. Woodland hills custom painter (clean backdrop, no logo, no pet)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: headerHeight,
            child: _buildHeader(context, headerHeight),
          ),

          // 2. Scrollable Body: Sheet cleanly overlaps header with zero excess bottom whitespace
          Positioned.fill(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Overlap offset: lets top curve of sheet overlap the hills by 26px
                  SizedBox(height: headerHeight - 26),

                  // Sheet Container constrained to reach bottom cleanly
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (screenHeight - (headerHeight - 26) - bottomInset)
                          .clamp(0.0, double.infinity),
                    ),
                    child: _buildSheetContainer(authState),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, double headerHeight) {
    return SizedBox(
      height: headerHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // 1. Vivid, Multi-layered Woodland Hills Art (more visible & richer)
          Positioned.fill(
            child: CustomPaint(
              painter: _AuthWoodlandHillsPainter(isDark: _isDark),
            ),
          ),

          // 2. Back Arrow cleanly placed on the left side
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(left: 16, top: 8),
              child: Align(
                alignment: Alignment.topLeft,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      if (widget.isInitialAuth) {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => const OnboardingFlow(),
                          ),
                        );
                      } else {
                        Navigator.pop(context);
                      }
                    },
                    borderRadius: BorderRadius.circular(22),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: (_isDark ? Colors.black : Colors.white)
                            .withValues(alpha: 0.65),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: (_isDark ? Colors.white24 : Colors.black12),
                          width: 0.8,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          Icons.arrow_back_rounded,
                          size: 20,
                          color: _textPri,
                        ),
                      ),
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

  Widget _buildSheetContainer(AuthState authState) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _isDark ? const Color(0xFF161E1A) : Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(32),
          topRight: Radius.circular(32),
        ),
        border: Border(
          top: BorderSide(
            color: _isDark ? const Color(0xFF26382E) : const Color(0xFFE5E7EB),
            width: 0.8,
          ),
        ),
      ),
      padding: EdgeInsets.fromLTRB(22, 14, 22, 18 + bottomPadding),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: _awaitingOtp
              ? _buildOtpView(authState)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Subtle Handle Bar
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: _isDark ? Colors.white24 : Colors.black12,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Title & Subtitle with smooth cross-fade
                    AnimatedCrossFade(
                      duration: const Duration(milliseconds: 280),
                      firstCurve: Curves.easeInOutCubic,
                      secondCurve: Curves.easeInOutCubic,
                      sizeCurve: Curves.easeInOutCubic,
                      crossFadeState: _isSignUp
                          ? CrossFadeState.showSecond
                          : CrossFadeState.showFirst,
                      firstChild: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome Back',
                            style: TextStyle(
                              fontFamily: GameTextStyles.displayFamily,
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                              color: _textPri,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Enter your credentials to continue your journey',
                            style: TextStyle(
                              fontSize: 13,
                              fontFamily: GameTextStyles.bodyFamily,
                              color: _textSec,
                            ),
                          ),
                        ],
                      ),
                      secondChild: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Create Account',
                            style: TextStyle(
                              fontFamily: GameTextStyles.displayFamily,
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                              color: _textPri,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Build habits, grow your companion',
                            style: TextStyle(
                              fontSize: 13,
                              fontFamily: GameTextStyles.bodyFamily,
                              color: _textSec,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Smooth Animated Transition between Login and Signup Forms
                    AnimatedCrossFade(
                      duration: const Duration(milliseconds: 280),
                      firstCurve: Curves.easeInOutCubic,
                      secondCurve: Curves.easeInOutCubic,
                      sizeCurve: Curves.easeInOutCubic,
                      crossFadeState: _isSignUp
                          ? CrossFadeState.showSecond
                          : CrossFadeState.showFirst,
                      firstChild: _buildLoginForm(authState),
                      secondChild: _buildSignUpForm(authState),
                    ),

                    const SizedBox(height: 14),
                    _buildDivider(),
                    const SizedBox(height: 12),
                    _buildGoogleBtn(authState),

                    // Dynamic switch link
                    const SizedBox(height: 14),
                    Center(
                      child: GestureDetector(
                        onTap: () => _switchTab(!_isSignUp),
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 4,
                            horizontal: 8,
                          ),
                          child: RichText(
                            text: TextSpan(
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 13.5,
                                color: _textSec,
                              ),
                              children: [
                                TextSpan(
                                  text: _isSignUp
                                      ? 'Already have an account? '
                                      : 'New to Pawkets? ',
                                ),
                                TextSpan(
                                  text: _isSignUp ? 'Log In' : 'Sign Up',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: _isDark
                                        ? GameTheme.primaryLight
                                        : GameTheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    if (widget.isInitialAuth) ...[
                      const SizedBox(height: 4),
                      _buildGuestBtn(),
                    ],
                  ],
                ),
        ),
      ),
    );
  }

  void _switchTab(bool signUp) {
    if (_isSignUp == signUp) return;
    FeedbackService.lightTap();
    setState(() {
      _isSignUp = signUp;
      if (signUp) {
        if (_signupEmailCtl.text.isEmpty && _loginEmailCtl.text.isNotEmpty) {
          _signupEmailCtl.text = _loginEmailCtl.text;
        }
      } else {
        if (_loginEmailCtl.text.isEmpty && _signupEmailCtl.text.isNotEmpty) {
          _loginEmailCtl.text = _signupEmailCtl.text;
        }
      }
      _clearFieldErrors();
    });
  }

  // ── Forgot Password Modal Sheet ────────────────────────────────────────

  void _showForgotPasswordSheet(BuildContext context) {
    FeedbackService.lightTap();
    final resetEmailCtl = TextEditingController(text: _loginEmailCtl.text);
    final newPassCtl = TextEditingController();
    final confirmPassCtl = TextEditingController();
    final isDark = _isDark;
    String? localError;
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? GameTheme.darkSurfaceCard : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (bCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
          return Padding(
            padding: EdgeInsets.fromLTRB(24, 20, 24, 20 + bottomInset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : Colors.black12,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Reset Password',
                  style: TextStyle(
                    fontFamily: GameTextStyles.displayFamily,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: _textPri,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Enter your registered email and a new password.',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 13,
                    color: _textSec,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: resetEmailCtl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _fieldDeco(label: 'Account Email'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newPassCtl,
                  obscureText: true,
                  decoration: _fieldDeco(label: 'New Password (min 8 chars)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: confirmPassCtl,
                  obscureText: true,
                  decoration: _fieldDeco(label: 'Confirm New Password'),
                ),
                if (localError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    localError!,
                    style: const TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 12,
                      color: GameTheme.accentRuby,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: isSubmitting
                        ? null
                        : () async {
                            final email = resetEmailCtl.text.trim();
                            final newPass = newPassCtl.text;
                            final confirm = confirmPassCtl.text;
                            if (email.isEmpty) {
                              setSheetState(() => localError = 'Please enter your email.');
                              return;
                            }
                            if (newPass.length < 8) {
                              setSheetState(() => localError = 'Password must be at least 8 characters.');
                              return;
                            }
                            if (newPass != confirm) {
                              setSheetState(() => localError = 'Passwords do not match.');
                              return;
                            }
                            setSheetState(() {
                              isSubmitting = true;
                              localError = null;
                            });
                            final success = await ref
                                .read(authProvider.notifier)
                                .resetPasswordForEmail(
                                  email: email,
                                  newPassword: newPass,
                                );
                            if (!ctx.mounted) return;
                            if (success) {
                              Navigator.pop(ctx);
                              FeedbackService.levelUp();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  behavior: SnackBarBehavior.floating,
                                  content: Text('Password reset successfully! You can now log in.'),
                                ),
                              );
                            } else {
                              final authErr = ref.read(authProvider).errorMessage;
                              setSheetState(() {
                                isSubmitting = false;
                                localError = authErr ?? 'Could not reset password.';
                              });
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isSubmitting
                          ? (isDark ? const Color(0xFF232D27) : const Color(0xFFE5E7EB))
                          : GameTheme.primary,
                      foregroundColor: isSubmitting
                          ? (isDark ? GameTheme.darkTextMuted : GameTheme.lightTextMuted)
                          : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(GameRadius.pill),
                      ),
                      elevation: 0,
                    ),
                    child: isSubmitting
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                isDark ? GameTheme.darkTextMuted : GameTheme.lightTextMuted,
                              ),
                            ),
                          )
                        : const Text(
                            'Reset Password',
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ── Form Section ───────────────────────────────────────────────────────

  Widget _buildLoginForm(AuthState authState) {
    final bool canSubmit =
        _loginEmailCtl.text.trim().isNotEmpty && _loginPasswordCtl.text.isNotEmpty;
    final bool isLoading = _isSubmitting || authState.isLoading;

    return Padding(
      padding: const EdgeInsets.only(top: 8), // headroom ensures floating label is never clipped
      child: Column(
        key: const ValueKey('login_form'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _loginEmailCtl,
            focusNode: _loginEmailFocus,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            onChanged: (v) {
              setState(() {
                if (_emailError != null && v.trim().isNotEmpty) {
                  _emailError = null;
                }
              });
            },
            decoration: _fieldDeco(
              label: 'Email Address',
              hint: 'name@example.com',
              prefix: Icon(
                Icons.mail_outline_rounded,
                size: 20,
                color: _textMut,
              ),
              error: _emailError,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _loginPasswordCtl,
            focusNode: _loginPasswordFocus,
            obscureText: _obscureLoginPassword,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) {
              if (canSubmit && !isLoading) _submit();
            },
            onChanged: (v) {
              setState(() {
                if (_passwordError != null && v.isNotEmpty) _passwordError = null;
              });
            },
            decoration: _fieldDeco(
              label: 'Password',
              hint: 'Enter your password',
              prefix: Icon(
                Icons.lock_outline_rounded,
                size: 20,
                color: _textMut,
              ),
              error: _passwordError,
              suffix: IconButton(
                icon: Icon(
                  _obscureLoginPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: _textMut,
                  size: 20,
                ),
                onPressed: () =>
                    setState(() => _obscureLoginPassword = !_obscureLoginPassword),
                tooltip: 'Toggle password visibility',
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Options row: Keep me signed in (left) + Forgot Password? (right)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () => setState(() => _keepSignedIn = !_keepSignedIn),
                behavior: HitTestBehavior.opaque,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _keepSignedIn
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 19,
                      color: _keepSignedIn ? GameTheme.primary : _textMut,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'Keep me signed in',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontFamily: GameTextStyles.bodyFamily,
                        fontWeight: FontWeight.w500,
                        color: _textSec,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => _showForgotPasswordSheet(context),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Forgot Password?',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontFamily: GameTextStyles.bodyFamily,
                    fontWeight: FontWeight.w600,
                    color: _isDark ? GameTheme.primaryLight : GameTheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Semantics(
            label: 'Log in',
            button: true,
            child: PawketsButton(
              text: 'Log In',
              loading: isLoading,
              onTap: (canSubmit && !isLoading) ? _submit : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSignUpForm(AuthState authState) {
    final bool canSubmit = _signupNameCtl.text.trim().isNotEmpty &&
        _signupEmailCtl.text.trim().isNotEmpty &&
        _signupPasswordCtl.text.isNotEmpty &&
        _signupConfirmCtl.text.isNotEmpty &&
        _acceptedPolicy;
    final bool isLoading = _isSubmitting || authState.isLoading;

    return Padding(
      padding: const EdgeInsets.only(top: 8), // headroom ensures floating label is never clipped
      child: Column(
        key: const ValueKey('signup_form'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _signupNameCtl,
            focusNode: _signupNameFocus,
            keyboardType: TextInputType.name,
            textInputAction: TextInputAction.next,
            onChanged: (v) {
              setState(() {
                if (_nameError != null && v.trim().isNotEmpty) {
                  _nameError = null;
                }
              });
            },
            decoration: _fieldDeco(
              label: 'Full Name',
              hint: 'e.g. Pathfinder Alex',
              prefix: Icon(
                Icons.person_outline_rounded,
                size: 20,
                color: _textMut,
              ),
              error: _nameError,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _signupEmailCtl,
            focusNode: _signupEmailFocus,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            onChanged: (v) {
              setState(() {
                if (_emailError != null && v.trim().isNotEmpty) {
                  _emailError = null;
                }
              });
            },
            decoration: _fieldDeco(
              label: 'Email Address',
              hint: 'name@example.com',
              prefix: Icon(
                Icons.mail_outline_rounded,
                size: 20,
                color: _textMut,
              ),
              error: _emailError,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _signupPasswordCtl,
            focusNode: _signupPasswordFocus,
            obscureText: _obscureSignupPassword,
            textInputAction: TextInputAction.next,
            onChanged: (v) {
              setState(() {
                if (_passwordError != null && v.isNotEmpty) _passwordError = null;
              });
            },
            decoration: _fieldDeco(
              label: 'Password',
              hint: 'Create password',
              prefix: Icon(
                Icons.lock_outline_rounded,
                size: 20,
                color: _textMut,
              ),
              error: _passwordError,
              suffix: IconButton(
                icon: Icon(
                  _obscureSignupPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: _textMut,
                  size: 20,
                ),
                onPressed: () =>
                    setState(() => _obscureSignupPassword = !_obscureSignupPassword),
                tooltip: 'Toggle password visibility',
              ),
            ),
          ),
          // Clean Single-Line Password Strength Meter
          _buildPasswordStrengthMeter(),
          const SizedBox(height: 10),
          TextField(
            controller: _signupConfirmCtl,
            focusNode: _signupConfirmFocus,
            obscureText: _obscureSignupConfirm,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) {
              if (canSubmit && !isLoading) _submit();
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
              hint: 'Re-enter password',
              prefix: Icon(
                Icons.lock_outline_rounded,
                size: 20,
                color: _textMut,
              ),
              error: _confirmError,
              suffix: IconButton(
                icon: Icon(
                  _obscureSignupConfirm
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: _textMut,
                  size: 20,
                ),
                onPressed: () =>
                    setState(() => _obscureSignupConfirm = !_obscureSignupConfirm),
                tooltip: 'Toggle password visibility',
              ),
            ),
          ),
          const SizedBox(height: 12),
          _buildPolicyRow(),
          const SizedBox(height: 16),
          Semantics(
            label: 'Create account',
            button: true,
            child: PawketsButton(
              text: 'Create Account',
              loading: isLoading,
              onTap: (canSubmit && !isLoading) ? _submit : null,
            ),
          ),
        ],
      ),
    );
  }

  // ── Single-Line Password Strength Meter ────────────────────────────────

  Widget _buildPasswordStrengthMeter() {
    final pass = _signupPasswordCtl.text;
    if (pass.isEmpty) {
      return const SizedBox(height: 4);
    }

    final hasMinLength = pass.length >= 8;
    final hasUppercase = RegExp(r'[A-Z]').hasMatch(pass);
    final hasNumber = RegExp(r'[0-9]').hasMatch(pass);
    final hasSymbol = RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(pass);

    int score = 0;
    if (hasMinLength) score++;
    if (hasUppercase) score++;
    if (hasNumber) score++;
    if (hasSymbol) score++;

    Color activeCol;
    String labelText;
    switch (score) {
      case 1:
        activeCol = const Color(0xFFEF4444); // Red
        labelText = 'Weak';
        break;
      case 2:
        activeCol = const Color(0xFFF97316); // Orange
        labelText = 'Fair';
        break;
      case 3:
        activeCol = const Color(0xFFEAB308); // Amber/Yellow
        labelText = 'Good';
        break;
      case 4:
        activeCol = const Color(0xFF10B981); // Emerald Green
        labelText = 'Strong';
        break;
      default:
        activeCol = _isDark ? const Color(0xFF26382E) : const Color(0xFFE5E7EB);
        labelText = 'Too short';
    }

    final inactiveCol = _isDark ? const Color(0xFF26382E) : const Color(0xFFE5E7EB);

    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: List.generate(4, (i) {
                final isFilled = i < score;
                return Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    height: 4,
                    margin: EdgeInsets.only(right: i < 3 ? 5 : 0),
                    decoration: BoxDecoration(
                      color: isFilled ? activeCol : inactiveCol,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(width: 10),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: activeCol,
            ),
            child: Text(labelText),
          ),
        ],
      ),
    );
  }

  // ── Terms & Privacy Row ────────────────────────────────────────────────

  Widget _buildPolicyRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: Checkbox(
              value: _acceptedPolicy,
              activeColor: GameTheme.primary,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(5),
              ),
              side: BorderSide(
                color: _isDark ? const Color(0xFF3B5445) : const Color(0xFFCBD5E1),
                width: 1.5,
              ),
              onChanged: (v) => setState(() => _acceptedPolicy = v ?? false),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'I agree to ',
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
                    'Terms',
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
                  ' & ',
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
      ),
    );
  }

  Widget _buildDivider() {
    return Row(
      children: [
        Expanded(child: Divider(color: _border, thickness: 0.8)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'Or Continue With',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              fontFamily: GameTextStyles.bodyFamily,
              color: _textMut,
            ),
          ),
        ),
        Expanded(child: Divider(color: _border, thickness: 0.8)),
      ],
    );
  }

  Widget _buildGoogleBtn(AuthState authState) {
    final isLoading = _isGoogleSigningIn;
    final isBlocked = _isSubmitting || authState.isLoading || _isGuestSigningIn;

    return SizedBox(
      width: double.infinity,
      height: 50,
      child: Semantics(
        label: 'Continue with Google',
        button: true,
        child: OutlinedButton(
          onPressed: (isLoading || isBlocked) ? null : _handleGoogleSignIn,
          style: OutlinedButton.styleFrom(
            backgroundColor: isLoading
                ? (_isDark ? const Color(0xFF232D27) : const Color(0xFFE5E7EB))
                : (_isDark ? const Color(0xFF1E2822) : const Color(0xFFF4F6F8)),
            side: BorderSide(
              color: _isDark ? const Color(0xFF26382E) : const Color(0xFFE5E7EB),
              width: 0.8,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
          ),
          child: isLoading
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _isDark ? GameTheme.darkTextMuted : GameTheme.lightTextMuted,
                    ),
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
                        fontSize: 14,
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
    final isBlocked = _isSubmitting || _isGoogleSigningIn;

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Center(
        child: _isGuestSigningIn
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: _isDark ? const Color(0xFF232D27) : const Color(0xFFE5E7EB),
                  borderRadius: BorderRadius.circular(GameRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(_textSec),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Entering Sanctuary...',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontFamily: GameTextStyles.bodyFamily,
                        fontWeight: FontWeight.w600,
                        color: _textSec,
                      ),
                    ),
                  ],
                ),
              )
            : TextButton(
                onPressed: (isBlocked || _isGuestSigningIn)
                    ? null
                    : () async {
                        setState(() => _isGuestSigningIn = true);
                        try {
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
                        } finally {
                          if (mounted) setState(() => _isGuestSigningIn = false);
                        }
                      },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Quick Track as Guest',
                      style: TextStyle(
                        fontSize: 13,
                        fontFamily: GameTextStyles.bodyFamily,
                        fontWeight: FontWeight.w600,
                        color: _textSec,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 15,
                      color: _textSec,
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  // ── OTP Verification Section ──────────────────────────────────────────

  Widget _buildOtpView(AuthState authState) {
    final isLoading = _isSubmitting || authState.isLoading;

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
          'Enter the 6-digit code sent to ${_signupEmailCtl.text.trim()}',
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
          loading: isLoading,
          onTap: isLoading ? null : _verifyOtp,
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: isLoading ? null : () => setState(() => _awaitingOtp = false),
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

// ── Rich, High-Contrast Woodland Meadow & Forest Canvas Painter ─────────────

class _AuthWoodlandHillsPainter extends CustomPainter {
  final bool isDark;

  const _AuthWoodlandHillsPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Atmosphere / Sky Gradient
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [
                Color(0xFF081611),
                Color(0xFF0F2B1E),
                Color(0xFF163E2B),
                Color(0xFF1E523A),
              ]
            : const [
                Color(0xFFC4E7D7),
                Color(0xFFDCF4E7),
                Color(0xFFFEF3C7),
                Color(0xFFFDE68A),
              ],
        stops: const [0.0, 0.35, 0.70, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    // 2. Radiant Celestial Body (Warm Sun in Light Mode / Soft Moon in Dark Mode)
    final celestialCenter = Offset(w * 0.78, h * 0.28);

    if (isDark) {
      // Moon Halo
      final moonHaloPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF52B788).withValues(alpha: 0.30),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(center: celestialCenter, radius: 65),
        );
      canvas.drawCircle(celestialCenter, 65, moonHaloPaint);

      // Moon Disc
      final moonPaint = Paint()
        ..color = const Color(0xFFE8F7EE).withValues(alpha: 0.90)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(celestialCenter, 18, moonPaint);

      // Subtle Moon Crater Shadow
      final moonShadow = Paint()
        ..color = const Color(0xFF0C2218).withValues(alpha: 0.25);
      canvas.drawCircle(Offset(celestialCenter.dx - 4, celestialCenter.dy + 3), 5, moonShadow);
    } else {
      // Outer Sun Halo
      final sunOuterHalo = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFEF08A).withValues(alpha: 0.45),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(center: celestialCenter, radius: 75),
        );
      canvas.drawCircle(celestialCenter, 75, sunOuterHalo);

      // Inner Radiant Sun Halo
      final sunInnerHalo = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFDE047).withValues(alpha: 0.65),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(center: celestialCenter, radius: 45),
        );
      canvas.drawCircle(celestialCenter, 45, sunInnerHalo);

      // Sun Disc
      final sunDisc = Paint()
        ..color = const Color(0xFFFFFBEB)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(celestialCenter, 22, sunDisc);
    }

    // 3. Gentle Atmospheric Mist / Drifting Clouds
    final cloudPaint = Paint()
      ..color = (isDark ? const Color(0xFF28543E) : Colors.white).withValues(alpha: isDark ? 0.20 : 0.40)
      ..style = PaintingStyle.fill;

    _drawCloud(canvas, cloudPaint, Offset(w * 0.18, h * 0.22), 48, 14);
    _drawCloud(canvas, cloudPaint, Offset(w * 0.52, h * 0.16), 64, 18);
    _drawCloud(canvas, cloudPaint, Offset(w * 0.88, h * 0.32), 40, 12);

    // 4. Layer 1: Distant Misty Mountain Silhouette
    final distMtnPaint = Paint()
      ..color = (isDark ? const Color(0xFF0B2117) : const Color(0xFF90C5A8)).withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;

    final distMtnPath = Path()
      ..moveTo(0, h * 0.54)
      ..quadraticBezierTo(w * 0.15, h * 0.42, w * 0.32, h * 0.50)
      ..quadraticBezierTo(w * 0.55, h * 0.38, w * 0.78, h * 0.48)
      ..quadraticBezierTo(w * 0.90, h * 0.44, w, h * 0.52)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(distMtnPath, distMtnPaint);

    // 5. Layer 2: Midground Rolling Ridge with Evergreen Pine Canopy
    final midRidgePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [Color(0xFF143525), Color(0xFF0F261B)]
            : const [Color(0xFF62A37E), Color(0xFF4D8A66)],
      ).createShader(Rect.fromLTWH(0, h * 0.48, w, h * 0.52));

    final midRidgePath = Path()
      ..moveTo(0, h * 0.62)
      ..quadraticBezierTo(w * 0.25, h * 0.50, w * 0.55, h * 0.58)
      ..quadraticBezierTo(w * 0.80, h * 0.64, w, h * 0.54)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(midRidgePath, midRidgePaint);

    // Pine Trees along Midground Ridge
    final pinePaint = Paint()
      ..color = (isDark ? const Color(0xFF0D2419) : const Color(0xFF437A5A))
      ..style = PaintingStyle.fill;

    const pinePositions = [
      0.04, 0.12, 0.20, 0.29, 0.38, 0.48, 0.58, 0.68, 0.78, 0.88, 0.96
    ];
    for (int i = 0; i < pinePositions.length; i++) {
      final ratio = pinePositions[i];
      final px = w * ratio;
      // Interpolate approximate ridge height at this x
      final py = h * (0.54 + 0.08 * math.sin(ratio * math.pi * 1.5));
      final treeHeight = 24.0 + (i % 3) * 8.0;
      final treeWidth = 14.0 + (i % 2) * 4.0;
      _drawPineTree(canvas, pinePaint, px, py, treeWidth, treeHeight);
    }

    // 6. Layer 3: Foreground Vibrant Rolling Hill
    final fgHillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [Color(0xFF1C4934), Color(0xFF122E21)]
            : const [Color(0xFF4A9468), Color(0xFF33704B)],
      ).createShader(Rect.fromLTWH(0, h * 0.60, w, h * 0.40));

    final fgHillPath = Path()
      ..moveTo(0, h * 0.72)
      ..quadraticBezierTo(w * 0.32, h * 0.62, w * 0.68, h * 0.69)
      ..quadraticBezierTo(w * 0.88, h * 0.73, w, h * 0.66)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(fgHillPath, fgHillPaint);

    // 7. Atmospheric Details: Stars & Fireflies in Dark Mode, Wildflowers in Light Mode
    if (isDark) {
      // Twinkling Stars
      final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.80);
      const stars = [
        Offset(0.08, 0.12),
        Offset(0.24, 0.08),
        Offset(0.38, 0.22),
        Offset(0.46, 0.10),
        Offset(0.62, 0.18),
        Offset(0.70, 0.06),
        Offset(0.92, 0.15),
        Offset(0.85, 0.28),
        Offset(0.15, 0.32),
      ];
      for (final s in stars) {
        canvas.drawCircle(Offset(w * s.dx, h * s.dy), 1.5, starPaint);
      }

      // Glowing Fireflies hovering above the ridge
      final fireflyGlow = Paint()
        ..color = const Color(0xFFFDE047).withValues(alpha: 0.40);
      final fireflyCore = Paint()
        ..color = const Color(0xFFFEF08A);

      const fireflies = [
        Offset(0.18, 0.58),
        Offset(0.35, 0.52),
        Offset(0.50, 0.62),
        Offset(0.72, 0.56),
        Offset(0.86, 0.64),
      ];
      for (final f in fireflies) {
        final pt = Offset(w * f.dx, h * f.dy);
        canvas.drawCircle(pt, 5.0, fireflyGlow);
        canvas.drawCircle(pt, 2.0, fireflyCore);
      }
    } else {
      // Meadow Wildflowers (Tiny dots on the foreground hill)
      final flowerGold = Paint()..color = const Color(0xFFFACC15).withValues(alpha: 0.85);
      final flowerCoral = Paint()..color = const Color(0xFFFB7185).withValues(alpha: 0.85);
      final flowerWhite = Paint()..color = Colors.white.withValues(alpha: 0.90);

      const flowers = [
        Offset(0.08, 0.74),
        Offset(0.16, 0.76),
        Offset(0.26, 0.69),
        Offset(0.38, 0.68),
        Offset(0.48, 0.71),
        Offset(0.60, 0.70),
        Offset(0.74, 0.73),
        Offset(0.84, 0.71),
        Offset(0.92, 0.74),
      ];
      for (int i = 0; i < flowers.length; i++) {
        final fl = flowers[i];
        final p = (i % 3 == 0) ? flowerGold : (i % 3 == 1 ? flowerCoral : flowerWhite);
        canvas.drawCircle(Offset(w * fl.dx, h * fl.dy), 2.2, p);
      }
    }
  }

  void _drawCloud(Canvas canvas, Paint paint, Offset center, double width, double height) {
    final r = height * 0.9;
    canvas.drawCircle(Offset(center.dx - width * 0.25, center.dy), r, paint);
    canvas.drawCircle(Offset(center.dx + width * 0.25, center.dy), r * 0.8, paint);
    canvas.drawCircle(Offset(center.dx, center.dy - height * 0.3), r * 1.2, paint);
  }

  void _drawPineTree(Canvas canvas, Paint paint, double x, double baseY, double width, double height) {
    // 3-tier evergreen pine silhouette
    final p1 = Path()
      ..moveTo(x, baseY - height)
      ..lineTo(x + width * 0.5, baseY - height * 0.55)
      ..lineTo(x - width * 0.5, baseY - height * 0.55)
      ..close();
    canvas.drawPath(p1, paint);

    final p2 = Path()
      ..moveTo(x, baseY - height * 0.65)
      ..lineTo(x + width * 0.75, baseY - height * 0.25)
      ..lineTo(x - width * 0.75, baseY - height * 0.25)
      ..close();
    canvas.drawPath(p2, paint);

    final p3 = Path()
      ..moveTo(x, baseY - height * 0.35)
      ..lineTo(x + width, baseY)
      ..lineTo(x - width, baseY)
      ..close();
    canvas.drawPath(p3, paint);
  }

  @override
  bool shouldRepaint(covariant _AuthWoodlandHillsPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
