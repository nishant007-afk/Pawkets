import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/theme/game_theme.dart';
import '../../models/pet.dart';
import '../../providers/auth_provider.dart';
import '../../providers/app_providers.dart';
import 'main_navigation_screen.dart';
import 'onboarding_flow.dart';
import 'privacy_policy_page.dart';
import 'terms_of_service_page.dart';
import '../widgets/google_logo.dart';
import '../widgets/pawkets_button.dart';
import '../widgets/otp_digit_input.dart';
import '../widgets/pet_canvas.dart';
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
  bool _keepSignedIn = true;
  static bool _isGoogleSignInInitialized = false;

  late final TextEditingController _nameCtl;
  late final TextEditingController _emailCtl;
  late final TextEditingController _passwordCtl;
  late final TextEditingController _confirmCtl;
  late final TextEditingController _otpCtl;

  late final FocusNode _nameFocus;
  late final FocusNode _emailFocus;
  late final FocusNode _passwordFocus;
  late final FocusNode _confirmFocus;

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

    _nameFocus = FocusNode()..addListener(_onNameFocusChange);
    _emailFocus = FocusNode()..addListener(_onEmailFocusChange);
    _passwordFocus = FocusNode()..addListener(_onPasswordFocusChange);
    _confirmFocus = FocusNode()..addListener(_onConfirmFocusChange);
  }

  @override
  void dispose() {
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();

    _nameCtl.dispose();
    _emailCtl.dispose();
    _passwordCtl.dispose();
    _confirmCtl.dispose();
    _otpCtl.dispose();
    super.dispose();
  }

  void _onNameFocusChange() {
    if (!_nameFocus.hasFocus && _isSignUp) {
      _validateName();
    }
  }

  void _onEmailFocusChange() {
    if (!_emailFocus.hasFocus) {
      _validateEmail();
    }
  }

  void _onPasswordFocusChange() {
    if (!_passwordFocus.hasFocus) {
      _validatePassword();
    }
  }

  void _onConfirmFocusChange() {
    if (!_confirmFocus.hasFocus && _isSignUp) {
      _validateConfirm();
    }
  }

  void _validateName() {
    final name = _nameCtl.text.trim();
    setState(() {
      _nameError = name.isEmpty ? 'Name is required' : null;
    });
  }

  void _validateEmail() {
    final email = _emailCtl.text.trim();
    setState(() {
      if (email.isEmpty) {
        _emailError = 'Email is required';
      } else if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(email)) {
        _emailError = 'Please enter a valid email address';
      } else if (AuthNotifier.isDisposableEmail(email)) {
        _emailError = 'Disposable or temporary email addresses are not allowed';
      } else {
        _emailError = null;
      }
    });
  }

  void _validatePassword() {
    final password = _passwordCtl.text;
    setState(() {
      if (password.isEmpty) {
        _passwordError = 'Password is required';
      } else if (_isSignUp) {
        final err = AuthNotifier.validatePasswordComplexity(password);
        _passwordError = err;
      } else {
        _passwordError = null;
      }
    });
  }

  void _validateConfirm() {
    final confirm = _confirmCtl.text;
    final password = _passwordCtl.text;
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
        fontSize: 12,
        fontWeight: FontWeight.w600,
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
    final pet = ref.watch(petProvider);
    final screenHeight = MediaQuery.of(context).size.height;
    final headerHeight = (screenHeight * 0.38).clamp(220.0, 320.0);

    return Scaffold(
      backgroundColor: _isDark ? const Color(0xFF161E1A) : Colors.white,
      body: CustomScrollView(
        physics: const ClampingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: _buildHeader(context, headerHeight, pet),
          ),
          SliverToBoxAdapter(
            child: Transform.translate(
              offset: const Offset(0, -24),
              child: _buildSheetContainer(authState),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, double headerHeight, Pet pet) {
    return SizedBox(
      height: headerHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // 1. Woodland hills custom painter
          Positioned.fill(
            child: CustomPaint(
              painter: _AuthWoodlandHillsPainter(isDark: _isDark),
            ),
          ),

          // 2. Safe Area Top Branding & Back Button
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Brand Mark
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: GameTheme.primary.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.pets_rounded,
                            size: 18,
                            color: GameTheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Pawkets',
                        style: TextStyle(
                          fontFamily: GameTextStyles.displayFamily,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: _textPri,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ],
                  ),

                  // Back Button
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: _textPri,
                    tooltip: 'Back',
                    onPressed: () {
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
                  ),
                ],
              ),
            ),
          ),

          // 3. Center Companion Mascot
          Positioned(
            left: 0,
            right: 0,
            bottom: 24,
            child: Center(
              child: SizedBox(
                width: 125,
                height: 125,
                child: PetCanvas(
                  pet: pet,
                  size: 125,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSheetContainer(AuthState authState) {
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
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: _awaitingOtp
              ? _buildOtpView(authState)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Handle Bar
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
                    const SizedBox(height: 16),

                    // Title & Subtitle with smooth cross-fade
                    AnimatedCrossFade(
                      duration: const Duration(milliseconds: 300),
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

                    const SizedBox(height: 16),

                    // Smooth Animated Transition between Login and Signup Forms
                    AnimatedCrossFade(
                      duration: const Duration(milliseconds: 320),
                      firstCurve: Curves.easeInOutCubic,
                      secondCurve: Curves.easeInOutCubic,
                      sizeCurve: Curves.easeInOutCubic,
                      crossFadeState: _isSignUp
                          ? CrossFadeState.showSecond
                          : CrossFadeState.showFirst,
                      firstChild: _buildLoginForm(authState),
                      secondChild: _buildSignUpForm(authState),
                    ),

                    const SizedBox(height: 16),
                    _buildDivider(),
                    const SizedBox(height: 14),
                    _buildGoogleBtn(authState),

                    // Dynamic switch link
                    const SizedBox(height: 16),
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
                      const SizedBox(height: 6),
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
      _clearFieldErrors();
    });
  }

  // ── Forgot Password Modal Sheet ────────────────────────────────────────

  void _showForgotPasswordSheet(BuildContext context) {
    FeedbackService.lightTap();
    final resetEmailCtl = TextEditingController(text: _emailCtl.text);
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
            padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + bottomInset),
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
                const SizedBox(height: 20),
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
                      backgroundColor: GameTheme.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(GameRadius.pill),
                      ),
                      elevation: 0,
                    ),
                    child: isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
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
        _emailCtl.text.trim().isNotEmpty && _passwordCtl.text.isNotEmpty;

    return Column(
      key: const ValueKey('login_form'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _emailCtl,
          focusNode: _emailFocus,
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
        const SizedBox(height: 12),
        TextField(
          controller: _passwordCtl,
          focusNode: _passwordFocus,
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) {
            if (canSubmit) _submit();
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
            loading: authState.isLoading,
            onTap: canSubmit ? _submit : null,
          ),
        ),
      ],
    );
  }

  Widget _buildSignUpForm(AuthState authState) {
    final bool canSubmit = _nameCtl.text.trim().isNotEmpty &&
        _emailCtl.text.trim().isNotEmpty &&
        _passwordCtl.text.isNotEmpty &&
        _confirmCtl.text.isNotEmpty &&
        _acceptedPolicy;

    return Column(
      key: const ValueKey('signup_form'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _nameCtl,
          focusNode: _nameFocus,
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
        const SizedBox(height: 12),
        TextField(
          controller: _emailCtl,
          focusNode: _emailFocus,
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
        const SizedBox(height: 12),
        TextField(
          controller: _passwordCtl,
          focusNode: _passwordFocus,
          obscureText: _obscurePassword,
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
        const SizedBox(height: 8),
        _buildPasswordChecklist(),
        const SizedBox(height: 12),
        TextField(
          controller: _confirmCtl,
          focusNode: _confirmFocus,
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
            hint: 'Re-enter password',
            prefix: Icon(
              Icons.lock_outline_rounded,
              size: 20,
              color: _textMut,
            ),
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
        const SizedBox(height: 10),
        _buildPolicyRow(),
        const SizedBox(height: 16),
        Semantics(
          label: 'Create account',
          button: true,
          child: PawketsButton(
            text: 'Create Account',
            loading: authState.isLoading,
            onTap: canSubmit ? _submit : null,
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordChecklist() {
    final pass = _passwordCtl.text;
    final hasMinLength = pass.length >= 8;
    final hasUppercase = RegExp(r'[A-Z]').hasMatch(pass);
    final hasNumber = RegExp(r'[0-9]').hasMatch(pass);
    final hasSymbol = RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(pass);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: _isDark ? const Color(0xFF141D17) : const Color(0xFFF3F7F4),
        borderRadius: BorderRadius.circular(GameRadius.md),
        border: Border.all(
          color: _isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder,
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _buildCheckItem('At least 8 chars', hasMinLength)),
              const SizedBox(width: 8),
              Expanded(child: _buildCheckItem('One uppercase', hasUppercase)),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(child: _buildCheckItem('One number', hasNumber)),
              const SizedBox(width: 8),
              Expanded(child: _buildCheckItem('One symbol', hasSymbol)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCheckItem(String label, bool isMet) {
    final activeCol = _isDark ? GameTheme.primaryLight : GameTheme.primary;
    final inactiveCol = _isDark ? GameTheme.darkTextMuted : GameTheme.lightTextMuted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isMet ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
          size: 13,
          color: isMet ? activeCol : inactiveCol,
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 11,
              fontWeight: isMet ? FontWeight.w700 : FontWeight.w500,
              color: isMet ? (_isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary) : inactiveCol,
            ),
          ),
        ),
      ],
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
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: Semantics(
        label: 'Continue with Google',
        button: true,
        child: OutlinedButton(
          onPressed: (authState.isLoading || _isGoogleSigningIn)
              ? null
              : _handleGoogleSignIn,
          style: OutlinedButton.styleFrom(
            backgroundColor:
                _isDark ? const Color(0xFF1E2822) : const Color(0xFFF4F6F8),
            side: BorderSide(
              color: _isDark ? const Color(0xFF26382E) : const Color(0xFFE5E7EB),
              width: 0.8,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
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
    return Padding(
      padding: const EdgeInsets.only(top: 4),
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

class _AuthWoodlandHillsPainter extends CustomPainter {
  final bool isDark;

  const _AuthWoodlandHillsPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Woodland Sky Gradient (adapts to light and dark)
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [Color(0xFF13221B), Color(0xFF1B3328)]
            : const [Color(0xFFE6F0EA), Color(0xFFCFE3D6)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    // 2. Soft Ambient Sun/Moon Glow
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          (isDark ? const Color(0xFF52B788) : const Color(0xFFFEF3C7))
              .withValues(alpha: isDark ? 0.20 : 0.50),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(w * 0.5, h * 0.35),
          radius: w * 0.55,
        ),
      );
    canvas.drawCircle(Offset(w * 0.5, h * 0.35), w * 0.55, glowPaint);

    // 3. Layer 1: Distant Pine Silhouettes
    final pinePaint = Paint()
      ..color = (isDark ? const Color(0xFF0F291E) : const Color(0xFFB5D1C0))
          .withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < 9; i++) {
      final px = (w / 8) * i;
      final py = h * 0.58;
      final pineTree = Path()
        ..moveTo(px, py - 30)
        ..lineTo(px + 16, py + 8)
        ..lineTo(px - 16, py + 8)
        ..close()
        ..moveTo(px, py - 46)
        ..lineTo(px + 12, py - 16)
        ..lineTo(px - 12, py - 16)
        ..close();
      canvas.drawPath(pineTree, pinePaint);
    }

    // 4. Layer 2: Midground Rolling Hill
    final midHillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [Color(0xFF163226), Color(0xFF10251C)]
            : const [Color(0xFFB3D4C0), Color(0xFF9DC4AC)],
      ).createShader(Rect.fromLTWH(0, h * 0.52, w, h * 0.48));

    final midHillPath = Path()
      ..moveTo(0, h * 0.65)
      ..quadraticBezierTo(w * 0.30, h * 0.54, w * 0.65, h * 0.62)
      ..quadraticBezierTo(w * 0.85, h * 0.66, w, h * 0.58)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(midHillPath, midHillPaint);

    // 5. Layer 3: Foreground Rolling Hill (forming the base)
    final fgHillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [Color(0xFF1C3D2E), Color(0xFF13281F)]
            : const [Color(0xFF9EC7AE), Color(0xFF86B398)],
      ).createShader(Rect.fromLTWH(0, h * 0.68, w, h * 0.32));

    final fgHillPath = Path()
      ..moveTo(0, h * 0.76)
      ..quadraticBezierTo(w * 0.35, h * 0.68, w * 0.68, h * 0.74)
      ..quadraticBezierTo(w * 0.88, h * 0.78, w, h * 0.70)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(fgHillPath, fgHillPaint);

    // 6. Glowing Fireflies / Star Particles
    final starPaint = Paint()
      ..color = (isDark ? const Color(0xFFFDE047) : const Color(0xFF52B788))
          .withValues(alpha: isDark ? 0.70 : 0.40);
    const starOffsets = [
      Offset(0.12, 0.22),
      Offset(0.28, 0.15),
      Offset(0.48, 0.28),
      Offset(0.72, 0.18),
      Offset(0.85, 0.25),
      Offset(0.60, 0.40),
      Offset(0.20, 0.45),
    ];
    for (final pt in starOffsets) {
      canvas.drawCircle(Offset(w * pt.dx, h * pt.dy), 2.0, starPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _AuthWoodlandHillsPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
