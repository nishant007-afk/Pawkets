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

class _AuthPageState extends ConsumerState<AuthPage>
    with SingleTickerProviderStateMixin {
  late bool _isSignUp;
  bool _acceptedPolicy = false;
  bool _awaitingOtp = false;
  bool _isSubmitting = false;
  bool _isGoogleSigningIn = false;
  bool _isGuestSigningIn = false;
  bool _keepSignedIn = true;
  static bool _isGoogleSignInInitialized = false;

  late final AnimationController _ambientCtl;

  // Login Controllers & Focus Nodes
  late final TextEditingController _loginEmailCtl;
  late final TextEditingController _loginPasswordCtl;
  late final FocusNode _loginEmailFocus;
  late final FocusNode _loginPasswordFocus;

  // Sign Up Controllers & Focus Nodes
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

    _ambientCtl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    )..repeat(reverse: true);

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
    _ambientCtl.dispose();
    _loginEmailFocus.dispose();
    _loginPasswordFocus.dispose();
    _signupNameFocus.dispose();
    _signupEmailFocus.dispose();
    _signupPasswordFocus.dispose();
    _signupConfirmFocus.dispose();

    _loginEmailCtl.dispose();
    _loginPasswordCtl.dispose();
    _signupNameCtl.dispose();
    _signupEmailCtl.dispose();
    _signupPasswordCtl.dispose();
    _signupConfirmCtl.dispose();
    _otpCtl.dispose();
    super.dispose();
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
        serverClientId:
            '560859214879-2nfs8s8bbk24v668v10b4npijbuf5ol2.apps.googleusercontent.com',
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
        GameTheme.smoothRoute(const MainNavigationScreen(initialIndex: 0)),
        (route) => false,
      );
    } else {
      Navigator.pop(context);
    }
  }

  // ── Theme helpers (Warm Terracotta & Oat System) ───────────────────────

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _canvasBg => GameTheme.canvasOf(_isDark);
  Color get _sheetBg => GameTheme.surfaceOf(_isDark);
  Color get _fieldFill => GameTheme.surfaceElevatedOf(_isDark);
  Color get _border => GameTheme.borderOf(_isDark);
  Color get _textPri => GameTheme.textPrimaryOf(_isDark);
  Color get _textSec => GameTheme.textSecondaryOf(_isDark);
  Color get _textMut => GameTheme.textMutedOf(_isDark);
  Color get _primaryCol => GameTheme.primaryOf(_isDark);

  InputDecoration _cleanFieldDeco({
    required String hint,
    Widget? prefix,
    Widget? suffix,
    String? error,
  }) {
    final hasError = error != null;
    return InputDecoration(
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
      fillColor: _fieldFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(GameRadius.lg),
        borderSide: BorderSide(color: _border, width: 1.0),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(GameRadius.lg),
        borderSide: BorderSide(
          color: hasError ? GameTheme.accentRuby : _border,
          width: 1.0,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(GameRadius.lg),
        borderSide: BorderSide(
          color: hasError ? GameTheme.accentRuby : _primaryCol,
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
    final headerHeight = (screenHeight * 0.38).clamp(235.0, 310.0);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      backgroundColor: _canvasBg,
      body: Stack(
        children: [
          // 1. Animated Warm Terracotta Horizon Art Header
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: headerHeight,
            child: _buildHeader(context, headerHeight),
          ),

          // 2. Sheet Container starting from header curve down with NO empty gap
          Positioned.fill(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: headerHeight - 28),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight:
                          (screenHeight - (headerHeight - 28) - bottomInset)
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
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return SizedBox(
      height: headerHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // 1. Animated Custom Horizon Art Painter (Cozy Sanctuary Landscape)
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _ambientCtl,
              builder: (context, _) => CustomPaint(
                painter: _AuthWoodlandHillsPainter(
                  isDark: _isDark,
                  ambientPhase: reduceMotion ? 0.5 : _ambientCtl.value,
                ),
              ),
            ),
          ),

          // 2. Top Navigation & Sanctuary Pill Badge
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        if (widget.isInitialAuth) {
                          Navigator.of(context).pushReplacement(
                            GameTheme.smoothRoute(const OnboardingFlow()),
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
                          color: (_isDark
                                  ? const Color(0xFF241E1C)
                                  : Colors.white)
                              .withValues(alpha: 0.90),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _border,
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
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: (_isDark
                              ? const Color(0xFF241E1C)
                              : Colors.white)
                          .withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(GameRadius.pill),
                      border: Border.all(color: _border, width: 0.8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.spa_rounded,
                          size: 14,
                          color: _primaryCol,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Pawkets Sanctuary',
                          style: TextStyle(
                            fontFamily: GameTextStyles.bodyFamily,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: _textPri,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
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
        color: _sheetBg,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(GameRadius.xxl),
          topRight: Radius.circular(GameRadius.xxl),
        ),
        border: Border(
          top: BorderSide(
            color: _border,
            width: 1.0,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: _isDark ? 0.35 : 0.06),
            blurRadius: 18,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(24, 14, 24, 18 + bottomPadding),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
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

                      // Segmented Pill Mode Switcher
                      _buildModeTogglePill(),
                      const SizedBox(height: 16),

                      // Title & Subtitle
                      Text(
                        _isSignUp ? 'Create Account' : 'Welcome Back',
                        style: TextStyle(
                          fontFamily: GameTextStyles.displayFamily,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: _textPri,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _isSignUp
                            ? 'Begin your mindful journey with a companion'
                            : 'Sign in and pick up where you left off',
                        style: TextStyle(
                          fontSize: 13,
                          fontFamily: GameTextStyles.bodyFamily,
                          color: _textSec,
                        ),
                      ),

                      if (authState.errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: GameTheme.accentRuby.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(GameRadius.md),
                            border: Border.all(
                              color:
                                  GameTheme.accentRuby.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 17,
                                color: GameTheme.accentRuby,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  authState.errorMessage!,
                                  style: const TextStyle(
                                    fontFamily: GameTextStyles.bodyFamily,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: GameTheme.accentRuby,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 16),

                      // Smooth Transition between Login and Signup Forms
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0.0, 0.03),
                                end: Offset.zero,
                              ).animate(animation),
                              child: child,
                            ),
                          );
                        },
                        child: _isSignUp
                            ? _buildSignUpForm(authState)
                            : _buildLoginForm(authState),
                      ),

                      const SizedBox(height: 14),
                      _buildDivider(),
                      const SizedBox(height: 14),
                      _buildGoogleBtn(authState),

                      const SizedBox(height: 14),
                      Center(
                        child: GestureDetector(
                          onTap: () => _switchTab(!_isSignUp),
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 3,
                              horizontal: 8,
                            ),
                            child: RichText(
                              text: TextSpan(
                                style: TextStyle(
                                  fontFamily: GameTextStyles.bodyFamily,
                                  fontSize: 13,
                                  color: _textSec,
                                ),
                                children: [
                                  TextSpan(
                                    text: _isSignUp
                                        ? 'Already have an account? '
                                        : 'Don\'t have an account? ',
                                  ),
                                  TextSpan(
                                    text: _isSignUp ? 'Log In' : 'Sign Up',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: _primaryCol,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      if (widget.isInitialAuth) ...[
                        const SizedBox(height: 6),
                        _buildGuestBtn(),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildModeTogglePill() {
    return Container(
      height: 40,
      padding: const EdgeInsets.all(3.5),
      decoration: BoxDecoration(
        color: _fieldFill,
        borderRadius: BorderRadius.circular(GameRadius.pill),
        border: Border.all(color: _border, width: 0.8),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => _switchTab(false),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  color: !_isSignUp ? _sheetBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(GameRadius.pill),
                  boxShadow: !_isSignUp
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: _isDark ? 0.25 : 0.06,
                            ),
                            blurRadius: 6,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : const [],
                ),
                alignment: Alignment.center,
                child: Text(
                  'Sign In',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 12.5,
                    fontWeight: !_isSignUp ? FontWeight.w700 : FontWeight.w600,
                    color: !_isSignUp ? _textPri : _textSec,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => _switchTab(true),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  color: _isSignUp ? _sheetBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(GameRadius.pill),
                  boxShadow: _isSignUp
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: _isDark ? 0.25 : 0.06,
                            ),
                            blurRadius: 6,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : const [],
                ),
                alignment: Alignment.center,
                child: Text(
                  'New Account',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 12.5,
                    fontWeight: _isSignUp ? FontWeight.w700 : FontWeight.w600,
                    color: _isSignUp ? _textPri : _textSec,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _switchTab(bool signUp) {
    if (_isSignUp == signUp) return;
    FocusManager.instance.primaryFocus?.unfocus();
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
      backgroundColor: GameTheme.surfaceOf(isDark),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(GameRadius.xxl),
        ),
      ),
      builder: (bCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
          return Padding(
            padding: EdgeInsets.fromLTRB(22, 16, 22, 18 + bottomInset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 32,
                    height: 3.5,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : Colors.black12,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Reset Password',
                  style: TextStyle(
                    fontFamily: GameTextStyles.displayFamily,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: _textPri,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Enter your registered email and a new password.',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 12.5,
                    color: _textSec,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Account Email',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    fontFamily: GameTextStyles.bodyFamily,
                    color: _textPri,
                  ),
                ),
                const SizedBox(height: 5),
                TextField(
                  controller: resetEmailCtl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _cleanFieldDeco(hint: 'name@example.com'),
                ),
                const SizedBox(height: 10),
                Text(
                  'New Password (min 8 chars)',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    fontFamily: GameTextStyles.bodyFamily,
                    color: _textPri,
                  ),
                ),
                const SizedBox(height: 5),
                TextField(
                  controller: newPassCtl,
                  obscureText: true,
                  decoration: _cleanFieldDeco(hint: 'Enter new password'),
                ),
                const SizedBox(height: 10),
                Text(
                  'Confirm New Password',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    fontFamily: GameTextStyles.bodyFamily,
                    color: _textPri,
                  ),
                ),
                const SizedBox(height: 5),
                TextField(
                  controller: confirmPassCtl,
                  obscureText: true,
                  decoration: _cleanFieldDeco(hint: 'Re-enter new password'),
                ),
                if (localError != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    localError!,
                    style: const TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 11.5,
                      color: GameTheme.accentRuby,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                PawketsButton(
                  text: 'Reset Password',
                  height: 48,
                  loading: isSubmitting,
                  onTap: isSubmitting
                      ? null
                      : () async {
                          final email = resetEmailCtl.text.trim();
                          final newPass = newPassCtl.text;
                          final confirm = confirmPassCtl.text;
                          if (email.isEmpty) {
                            setSheetState(
                                () => localError = 'Please enter your email.');
                            return;
                          }
                          if (newPass.length < 8) {
                            setSheetState(() => localError =
                                'Password must be at least 8 characters.');
                            return;
                          }
                          if (newPass != confirm) {
                            setSheetState(
                                () => localError = 'Passwords do not match.');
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
                                content: Text(
                                    'Password reset successfully! You can now log in.'),
                              ),
                            );
                          } else {
                            final authErr =
                                ref.read(authProvider).errorMessage;
                            setSheetState(() {
                              isSubmitting = false;
                              localError =
                                  authErr ?? 'Could not reset password.';
                            });
                          }
                        },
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
    final bool canSubmit = _loginEmailCtl.text.trim().isNotEmpty &&
        _loginPasswordCtl.text.isNotEmpty;
    final bool isLoading = _isSubmitting || authState.isLoading;

    return Column(
      key: const ValueKey('login_form'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Email Address',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            fontFamily: GameTextStyles.bodyFamily,
            color: _emailError != null ? GameTheme.accentRuby : _textPri,
          ),
        ),
        const SizedBox(height: 5),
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
          decoration: _cleanFieldDeco(
            hint: 'name@example.com',
            prefix: Icon(
              Icons.mail_outline_rounded,
              size: 19,
              color: _textMut,
            ),
            error: _emailError,
          ),
        ),

        const SizedBox(height: 10),

        Text(
          'Password',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            fontFamily: GameTextStyles.bodyFamily,
            color: _passwordError != null ? GameTheme.accentRuby : _textPri,
          ),
        ),
        const SizedBox(height: 5),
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
          decoration: _cleanFieldDeco(
            hint: 'Enter your password',
            prefix: Icon(
              Icons.lock_outline_rounded,
              size: 19,
              color: _textMut,
            ),
            error: _passwordError,
            suffix: IconButton(
              icon: Icon(
                _obscureLoginPassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: _textMut,
                size: 19,
              ),
              onPressed: () => setState(
                  () => _obscureLoginPassword = !_obscureLoginPassword),
              tooltip: 'Toggle password visibility',
            ),
          ),
        ),

        const SizedBox(height: 8),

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
                    size: 18,
                    color: _keepSignedIn ? _primaryCol : _textMut,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Keep me signed in',
                    style: TextStyle(
                      fontSize: 12,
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
                  fontSize: 12,
                  fontFamily: GameTextStyles.bodyFamily,
                  fontWeight: FontWeight.w700,
                  color: _primaryCol,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        Semantics(
          label: 'Log in',
          button: true,
          child: PawketsButton(
            text: 'Log In',
            icon: Icon(
              Icons.arrow_forward_rounded,
              size: 18,
              color: (canSubmit && !isLoading)
                  ? GameTheme.onPrimaryOf(_isDark)
                  : _textMut,
            ),
            height: 50,
            loading: isLoading,
            onTap: (canSubmit && !isLoading) ? _submit : null,
          ),
        ),
      ],
    );
  }

  Widget _buildSignUpForm(AuthState authState) {
    final bool canSubmit = _signupNameCtl.text.trim().isNotEmpty &&
        _signupEmailCtl.text.trim().isNotEmpty &&
        _signupPasswordCtl.text.isNotEmpty &&
        _signupConfirmCtl.text.isNotEmpty &&
        _acceptedPolicy;
    final bool isLoading = _isSubmitting || authState.isLoading;

    return Column(
      key: const ValueKey('signup_form'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Full Name',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            fontFamily: GameTextStyles.bodyFamily,
            color: _nameError != null ? GameTheme.accentRuby : _textPri,
          ),
        ),
        const SizedBox(height: 5),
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
          decoration: _cleanFieldDeco(
            hint: 'e.g. Pathfinder Alex',
            prefix: Icon(
              Icons.person_outline_rounded,
              size: 19,
              color: _textMut,
            ),
            error: _nameError,
          ),
        ),

        const SizedBox(height: 10),

        Text(
          'Email Address',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            fontFamily: GameTextStyles.bodyFamily,
            color: _emailError != null ? GameTheme.accentRuby : _textPri,
          ),
        ),
        const SizedBox(height: 5),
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
          decoration: _cleanFieldDeco(
            hint: 'name@example.com',
            prefix: Icon(
              Icons.mail_outline_rounded,
              size: 19,
              color: _textMut,
            ),
            error: _emailError,
          ),
        ),

        const SizedBox(height: 10),

        Text(
          'Password',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            fontFamily: GameTextStyles.bodyFamily,
            color: _passwordError != null ? GameTheme.accentRuby : _textPri,
          ),
        ),
        const SizedBox(height: 5),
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
          decoration: _cleanFieldDeco(
            hint: 'Create password',
            prefix: Icon(
              Icons.lock_outline_rounded,
              size: 19,
              color: _textMut,
            ),
            error: _passwordError,
            suffix: IconButton(
              icon: Icon(
                _obscureSignupPassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: _textMut,
                size: 19,
              ),
              onPressed: () => setState(
                  () => _obscureSignupPassword = !_obscureSignupPassword),
              tooltip: 'Toggle password visibility',
            ),
          ),
        ),

        _buildPasswordStrengthMeter(),

        const SizedBox(height: 8),

        Text(
          'Confirm Password',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            fontFamily: GameTextStyles.bodyFamily,
            color: _confirmError != null ? GameTheme.accentRuby : _textPri,
          ),
        ),
        const SizedBox(height: 5),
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
          decoration: _cleanFieldDeco(
            hint: 'Re-enter password',
            prefix: Icon(
              Icons.lock_outline_rounded,
              size: 19,
              color: _textMut,
            ),
            error: _confirmError,
            suffix: IconButton(
              icon: Icon(
                _obscureSignupConfirm
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: _textMut,
                size: 19,
              ),
              onPressed: () => setState(
                  () => _obscureSignupConfirm = !_obscureSignupConfirm),
              tooltip: 'Toggle password visibility',
            ),
          ),
        ),

        const SizedBox(height: 8),

        _buildPolicyRow(),

        const SizedBox(height: 12),

        Semantics(
          label: 'Create account',
          button: true,
          child: PawketsButton(
            text: 'Create Account',
            icon: Icon(
              Icons.arrow_forward_rounded,
              size: 18,
              color: (canSubmit && !isLoading)
                  ? GameTheme.onPrimaryOf(_isDark)
                  : _textMut,
            ),
            height: 50,
            loading: isLoading,
            onTap: (canSubmit && !isLoading) ? _submit : null,
          ),
        ),
      ],
    );
  }

  // ── Password Strength Meter & Criteria Pills ──────────────────────────

  Widget _buildPasswordStrengthMeter() {
    final pass = _signupPasswordCtl.text;
    if (pass.isEmpty) {
      return const SizedBox(height: 2);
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
        activeCol = const Color(0xFFE0533C);
        labelText = 'Weak';
        break;
      case 2:
        activeCol = const Color(0xFFF97316);
        labelText = 'Fair';
        break;
      case 3:
        activeCol = const Color(0xFFDFA038);
        labelText = 'Good';
        break;
      case 4:
        activeCol = GameTheme.forestOf(_isDark);
        labelText = 'Strong';
        break;
      default:
        activeCol = _border;
        labelText = 'Too short';
    }

    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: List.generate(4, (i) {
                    final isFilled = i < score;
                    return Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 3.5,
                        margin: EdgeInsets.only(right: i < 3 ? 4 : 0),
                        decoration: BoxDecoration(
                          color: isFilled ? activeCol : _border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(width: 8),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 180),
                style: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: activeCol,
                ),
                child: Text(labelText),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              _buildCriteriaChip('8+ chars', hasMinLength),
              _buildCriteriaChip('1 uppercase', hasUppercase),
              _buildCriteriaChip('1 number', hasNumber),
              _buildCriteriaChip('1 symbol', hasSymbol),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCriteriaChip(String label, bool met) {
    final col = met ? GameTheme.forestOf(_isDark) : _textMut;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          met ? Icons.check_circle_rounded : Icons.circle_outlined,
          size: 11,
          color: col,
        ),
        const SizedBox(width: 3),
        Text(
          label,
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 10.5,
            fontWeight: met ? FontWeight.w700 : FontWeight.w500,
            color: col,
          ),
        ),
      ],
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
            width: 20,
            height: 20,
            child: Checkbox(
              value: _acceptedPolicy,
              activeColor: _primaryCol,
              checkColor: GameTheme.onPrimaryOf(_isDark),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
              side: BorderSide(
                color: _border,
                width: 1.2,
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
                  'I agree to ',
                  style: TextStyle(
                    fontSize: 12,
                    fontFamily: GameTextStyles.bodyFamily,
                    color: _textSec,
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    GameTheme.smoothRoute(const TermsOfServicePage()),
                  ),
                  child: Text(
                    'Terms',
                    style: TextStyle(
                      fontSize: 12,
                      fontFamily: GameTextStyles.bodyFamily,
                      fontWeight: FontWeight.w700,
                      color: _primaryCol,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
                Text(
                  ' & ',
                  style: TextStyle(
                    fontSize: 12,
                    fontFamily: GameTextStyles.bodyFamily,
                    color: _textSec,
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    GameTheme.smoothRoute(const PrivacyPolicyPage()),
                  ),
                  child: Text(
                    'Privacy Policy',
                    style: TextStyle(
                      fontSize: 12,
                      fontFamily: GameTextStyles.bodyFamily,
                      fontWeight: FontWeight.w700,
                      color: _primaryCol,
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

  // ── Divider with subtle text ──────────────────────────────────────────

  Widget _buildDivider() {
    return Row(
      children: [
        Expanded(
          child: Divider(
            color: _border,
            thickness: 0.8,
            height: 1,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'Or continue with',
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: _textMut,
            ),
          ),
        ),
        Expanded(
          child: Divider(
            color: _border,
            thickness: 0.8,
            height: 1,
          ),
        ),
      ],
    );
  }

  Widget _buildGoogleBtn(AuthState authState) {
    final isLoading = _isGoogleSigningIn;
    final isBlocked = _isSubmitting || authState.isLoading || _isGuestSigningIn;

    return SizedBox(
      width: double.infinity,
      height: 48,
      child: Semantics(
        label: 'Continue with Google',
        button: true,
        child: OutlinedButton(
          onPressed: (isLoading || isBlocked) ? null : _handleGoogleSignIn,
          style: OutlinedButton.styleFrom(
            backgroundColor: isLoading
                ? (_isDark ? const Color(0xFF1E1715) : const Color(0xFFE8DFD5))
                : _fieldFill,
            side: BorderSide(
              color: _border,
              width: 1.0,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(GameRadius.pill),
            ),
            elevation: 0,
          ),
          child: isLoading
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.0,
                    valueColor: AlwaysStoppedAnimation<Color>(_textMut),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const GoogleLogo(size: 17),
                    const SizedBox(width: 9),
                    Text(
                      'Continue with Google',
                      style: TextStyle(
                        fontSize: 13.5,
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
      padding: const EdgeInsets.only(top: 2),
      child: Center(
        child: _isGuestSigningIn
            ? Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: _fieldFill,
                  borderRadius: BorderRadius.circular(GameRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 13,
                      height: 13,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.8,
                        valueColor: AlwaysStoppedAnimation<Color>(_textSec),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'Entering Sanctuary...',
                      style: TextStyle(
                        fontSize: 12,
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
                          await ref
                              .read(authProvider.notifier)
                              .continueAsGuest();
                          ref
                              .read(storageServiceProvider)
                              .saveHasSelectedStarterPet(true);
                          ref
                              .read(storageServiceProvider)
                              .saveHasSeenTutorial(true);
                          if (mounted) {
                            Navigator.of(context).pushAndRemoveUntil(
                              GameTheme.smoothRoute(
                                const MainNavigationScreen(initialIndex: 0),
                              ),
                              (route) => false,
                            );
                          }
                        } finally {
                          if (mounted) {
                            setState(() => _isGuestSigningIn = false);
                          }
                        }
                      },
                style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Quick Track as Guest',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontFamily: GameTextStyles.bodyFamily,
                        fontWeight: FontWeight.w600,
                        color: _textSec,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 14,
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
      key: const ValueKey('otp_view'),
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _primaryCol.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.mark_email_read_outlined,
            size: 32,
            color: _primaryCol,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Email Verification',
          style: GameTextStyles.h2.copyWith(color: _textPri),
        ),
        const SizedBox(height: 6),
        Text(
          'Enter the 6-digit code sent to ${_signupEmailCtl.text.trim()}',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontFamily: GameTextStyles.bodyFamily,
            color: _textSec,
          ),
        ),

        const SizedBox(height: 20),
        OtpDigitInput(
          controller: _otpCtl,
          autoFocus: true,
          errorText: _otpError,
          onChanged: (_) {
            if (_otpError != null) setState(() => _otpError = null);
          },
          onCompleted: (_) => _verifyOtp(),
        ),
        const SizedBox(height: 20),
        PawketsButton(
          text: 'Verify & Create Account',
          height: 48,
          loading: isLoading,
          onTap: isLoading ? null : _verifyOtp,
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed:
              isLoading ? null : () => setState(() => _awaitingOtp = false),
          style: TextButton.styleFrom(foregroundColor: _textSec),
          child: const Text(
            'Edit Registration Details',
            style: TextStyle(
              fontSize: 12.5,
              fontFamily: GameTextStyles.bodyFamily,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Animated Warm Terracotta & Oat Horizon Canvas Painter ───────────────────

class _AuthWoodlandHillsPainter extends CustomPainter {
  final bool isDark;
  final double ambientPhase;

  const _AuthWoodlandHillsPainter({
    required this.isDark,
    required this.ambientPhase,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final wave = math.sin(ambientPhase * math.pi);

    // 1. Atmosphere Gradient: Soft Sunbaked Morning Sky / Roasted Cacao Night
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [
                Color(0xFF0F0D0C),
                Color(0xFF191412),
                Color(0xFF261D19),
                Color(0xFF332520),
              ]
            : const [
                Color(0xFFFBF4ED),
                Color(0xFFF6E3D5),
                Color(0xFFFAE8D3),
                Color(0xFFFDE9CE),
              ],
        stops: const [0.0, 0.35, 0.70, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    // 2. Radiant Celestial Body with Breathing Halo
    final celestialCenter = Offset(w * 0.76, h * 0.19 - 2.0 * wave);

    if (isDark) {
      final moonHaloPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFE87A54).withValues(alpha: 0.22 + 0.08 * wave),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(center: celestialCenter, radius: 48 + 8 * wave),
        );
      canvas.drawCircle(celestialCenter, 48 + 8 * wave, moonHaloPaint);

      final moonPaint = Paint()
        ..color = const Color(0xFFFDEBD0).withValues(alpha: 0.92)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(celestialCenter, 15, moonPaint);

      final moonShadow = Paint()
        ..color = const Color(0xFF1C1310).withValues(alpha: 0.25);
      canvas.drawCircle(
        Offset(celestialCenter.dx - 3.5, celestialCenter.dy + 2.5),
        4.0,
        moonShadow,
      );
    } else {
      final sunOuterHalo = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFF5B041).withValues(alpha: 0.32 + 0.08 * wave),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(center: celestialCenter, radius: 58 + 8 * wave),
        );
      canvas.drawCircle(celestialCenter, 58 + 8 * wave, sunOuterHalo);

      final sunInnerHalo = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFAD7A0).withValues(alpha: 0.55),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(center: celestialCenter, radius: 34 + 4 * wave),
        );
      canvas.drawCircle(celestialCenter, 34 + 4 * wave, sunInnerHalo);

      final sunDisc = Paint()
        ..color = const Color(0xFFFFFBF5)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(celestialCenter, 16, sunDisc);
    }

    // 3. Drifting Horizon Mist Wisps
    final mistPaint = Paint()
      ..color = (isDark ? const Color(0xFF3D2A22) : Colors.white)
          .withValues(alpha: isDark ? 0.22 : 0.42)
      ..style = PaintingStyle.fill;

    _drawMistWisp(
      canvas,
      mistPaint,
      Offset(w * 0.20 + 10 * ambientPhase, h * 0.17),
      48,
      10,
    );
    _drawMistWisp(
      canvas,
      mistPaint,
      Offset(w * 0.52 - 8 * ambientPhase, h * 0.13),
      62,
      12,
    );

    // 4. Layer 1: Distant Misty Mesa / Mountain Silhouettes
    final distMtnPaint = Paint()
      ..color = (isDark ? const Color(0xFF1C1411) : const Color(0xFFD8B8A6))
          .withValues(alpha: isDark ? 0.65 : 0.45)
      ..style = PaintingStyle.fill;

    final distMtnPath = Path()
      ..moveTo(0, h * 0.48)
      ..quadraticBezierTo(w * 0.18, h * 0.38, w * 0.36, h * 0.44)
      ..quadraticBezierTo(w * 0.58, h * 0.35, w * 0.80, h * 0.42)
      ..quadraticBezierTo(w * 0.92, h * 0.39, w, h * 0.46)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(distMtnPath, distMtnPaint);

    // 5. Layer 2: Midground Rolling Warm Clay Ridge
    final midRidgePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [Color(0xFF201713), Color(0xFF17100D)]
            : const [Color(0xFFBD8B72), Color(0xFFA4725A)],
      ).createShader(Rect.fromLTWH(0, h * 0.44, w, h * 0.56));

    final midRidgePath = Path()
      ..moveTo(0, h * 0.56)
      ..quadraticBezierTo(w * 0.28, h * 0.46, w * 0.58, h * 0.53)
      ..quadraticBezierTo(w * 0.82, h * 0.58, w, h * 0.50)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(midRidgePath, midRidgePaint);

    // Natural Pine Tree Clusters with gentle wind sway
    final pinePaint = Paint()
      ..color = isDark ? const Color(0xFF1A261D) : const Color(0xFF4E6E52)
      ..style = PaintingStyle.fill;
    final sway = (ambientPhase - 0.5) * 1.8;

    _drawPineTree(canvas, pinePaint, w * 0.08, h * 0.53, 13, 23, sway);
    _drawPineTree(canvas, pinePaint, w * 0.14, h * 0.50, 15, 27, -sway * 0.8);
    _drawPineTree(canvas, pinePaint, w * 0.20, h * 0.48, 12, 21, sway);

    _drawPineTree(canvas, pinePaint, w * 0.42, h * 0.49, 13, 24, -sway);
    _drawPineTree(canvas, pinePaint, w * 0.48, h * 0.51, 16, 28, sway * 0.9);

    _drawPineTree(canvas, pinePaint, w * 0.88, h * 0.55, 14, 25, sway);
    _drawPineTree(canvas, pinePaint, w * 0.94, h * 0.52, 12, 20, -sway);

    // Illustrated Sanctuary Cottage Barn on the ridge
    final barnX = w * 0.64;
    final barnY = h * 0.52;

    final barnBodyPaint = Paint()
      ..color = isDark ? const Color(0xFF3A1C12) : const Color(0xFFC85A32)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(barnX - 16, barnY - 14, 32, 20),
        const Radius.circular(2),
      ),
      barnBodyPaint,
    );

    final roofPaint = Paint()
      ..color = isDark ? const Color(0xFF24110A) : const Color(0xFFA64420)
      ..style = PaintingStyle.fill;
    final roofPath = Path()
      ..moveTo(barnX - 19, barnY - 14)
      ..lineTo(barnX - 9, barnY - 26)
      ..lineTo(barnX + 9, barnY - 26)
      ..lineTo(barnX + 19, barnY - 14)
      ..close();
    canvas.drawPath(roofPath, roofPaint);

    // Warm Glowing Loft Window
    final windowGlow = Paint()
      ..color = (isDark ? const Color(0xFFF5B851) : const Color(0xFFFFF3D6))
          .withValues(alpha: 0.78 + 0.20 * wave);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(barnX, barnY - 19), width: 6, height: 5),
        const Radius.circular(1.2),
      ),
      windowGlow,
    );

    final doorPaint = Paint()
      ..color = isDark ? const Color(0xFF160B06) : const Color(0xFF6B2B15);
    canvas.drawRect(Rect.fromLTWH(barnX - 5, barnY - 2, 10, 8), doorPaint);

    final siloPaint = Paint()
      ..color = isDark ? const Color(0xFF28201D) : const Color(0xFFF3ECE3)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(barnX + 18, barnY - 18, 10, 24),
        const Radius.circular(2),
      ),
      siloPaint,
    );
    canvas.drawArc(
      Rect.fromLTWH(barnX + 18, barnY - 22, 10, 8),
      math.pi,
      math.pi,
      true,
      roofPaint,
    );

    // 6. Layer 3: Foreground Sweeping Terracotta Hill
    final fgHillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [Color(0xFF2D1E18), Color(0xFF1C130F)]
            : const [Color(0xFFC85A32), Color(0xFFA64420)],
      ).createShader(Rect.fromLTWH(0, h * 0.58, w, h * 0.42));

    final fgHillPath = Path()
      ..moveTo(0, h * 0.68)
      ..quadraticBezierTo(w * 0.30, h * 0.59, w * 0.65, h * 0.66)
      ..quadraticBezierTo(w * 0.88, h * 0.70, w, h * 0.63)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(fgHillPath, fgHillPaint);

    // 7. Animated Atmospheric Details: Twinkling Stars & Fireflies in Dark Mode, Wildflowers & Sun Motes in Light Mode
    if (isDark) {
      final starPaint = Paint()
        ..color =
            const Color(0xFFFDEBD0).withValues(alpha: 0.65 + 0.25 * wave);
      const stars = [
        Offset(0.08, 0.10),
        Offset(0.22, 0.07),
        Offset(0.36, 0.18),
        Offset(0.44, 0.08),
        Offset(0.60, 0.15),
        Offset(0.68, 0.05),
        Offset(0.90, 0.12),
        Offset(0.85, 0.24),
        Offset(0.14, 0.26),
      ];
      for (final s in stars) {
        canvas.drawCircle(Offset(w * s.dx, h * s.dy), 1.5, starPaint);
      }

      final fireflyGlow = Paint()
        ..color =
            const Color(0xFFF5B041).withValues(alpha: 0.28 + 0.18 * wave);
      final fireflyCore = Paint()..color = const Color(0xFFFDEBD0);

      const fireflies = [
        Offset(0.16, 0.55),
        Offset(0.32, 0.50),
        Offset(0.55, 0.58),
        Offset(0.70, 0.53),
        Offset(0.82, 0.60),
      ];
      for (int i = 0; i < fireflies.length; i++) {
        final f = fireflies[i];
        final bob = math.sin((ambientPhase + i * 0.25) * math.pi * 2) * 3.0;
        final pt = Offset(w * f.dx + bob * 0.5, h * f.dy + bob);
        canvas.drawCircle(pt, 4.2, fireflyGlow);
        canvas.drawCircle(pt, 1.8, fireflyCore);
      }
    } else {
      final flowerHoney = Paint()
        ..color = const Color(0xFFE5A93C).withValues(alpha: 0.88);
      final flowerCoral = Paint()
        ..color = const Color(0xFFD95B57).withValues(alpha: 0.88);
      final flowerCream = Paint()
        ..color = Colors.white.withValues(alpha: 0.92);

      const flowers = [
        Offset(0.08, 0.71),
        Offset(0.18, 0.69),
        Offset(0.28, 0.65),
        Offset(0.38, 0.64),
        Offset(0.50, 0.67),
        Offset(0.62, 0.66),
        Offset(0.74, 0.69),
        Offset(0.85, 0.68),
        Offset(0.93, 0.70),
      ];
      for (int i = 0; i < flowers.length; i++) {
        final fl = flowers[i];
        final p = (i % 3 == 0)
            ? flowerHoney
            : (i % 3 == 1 ? flowerCoral : flowerCream);
        canvas.drawCircle(
          Offset(w * fl.dx + sway * 0.4, h * fl.dy),
          2.1,
          p,
        );
      }
    }
  }

  void _drawMistWisp(
    Canvas canvas,
    Paint paint,
    Offset center,
    double width,
    double height,
  ) {
    final r = height * 0.85;
    canvas.drawCircle(Offset(center.dx - width * 0.25, center.dy), r, paint);
    canvas.drawCircle(
      Offset(center.dx + width * 0.25, center.dy),
      r * 0.8,
      paint,
    );
    canvas.drawCircle(
      Offset(center.dx, center.dy - height * 0.25),
      r * 1.1,
      paint,
    );
  }

  void _drawPineTree(
    Canvas canvas,
    Paint paint,
    double x,
    double baseY,
    double width,
    double height,
    double tipSway,
  ) {
    final p1 = Path()
      ..moveTo(x + tipSway, baseY - height)
      ..lineTo(x + width * 0.5 + tipSway * 0.5, baseY - height * 0.55)
      ..lineTo(x - width * 0.5 + tipSway * 0.5, baseY - height * 0.55)
      ..close();
    canvas.drawPath(p1, paint);

    final p2 = Path()
      ..moveTo(x + tipSway * 0.6, baseY - height * 0.65)
      ..lineTo(x + width * 0.75 + tipSway * 0.2, baseY - height * 0.25)
      ..lineTo(x - width * 0.75 + tipSway * 0.2, baseY - height * 0.25)
      ..close();
    canvas.drawPath(p2, paint);

    final p3 = Path()
      ..moveTo(x + tipSway * 0.25, baseY - height * 0.35)
      ..lineTo(x + width, baseY)
      ..lineTo(x - width, baseY)
      ..close();
    canvas.drawPath(p3, paint);
  }

  @override
  bool shouldRepaint(covariant _AuthWoodlandHillsPainter oldDelegate) =>
      oldDelegate.isDark != isDark ||
      oldDelegate.ambientPhase != ambientPhase;
}
