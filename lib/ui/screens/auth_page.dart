import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/theme/game_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/app_providers.dart';
import 'main_navigation_screen.dart';
import 'onboarding_flow_screen.dart';
import '../widgets/app_page_route.dart';
import 'privacy_policy_page.dart';
import 'terms_of_service_page.dart';
import '../widgets/pawkets_brand_logo.dart';
import '../widgets/google_logo.dart';

class AuthPage extends ConsumerStatefulWidget {
  final bool isInitialAuth;

  const AuthPage({super.key, this.isInitialAuth = false});

  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage> {
  bool _isSignUp = false;
  bool _acceptedPolicy = false;
  bool _awaitingOtp = false;
  bool _isGoogleSigningIn = false;
  static bool _isGoogleSignInInitialized = false;
  String? _currentOtpCode;
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  late final TextEditingController _confirmPasswordController;
  late final TextEditingController _otpController;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmPasswordError;
  String? _otpError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
    _otpController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmPasswordController.text;

    setState(() {
      _nameError = (_isSignUp && name.isEmpty) ? 'Enter a name' : null;
      _emailError = email.isEmpty ? 'Enter your email' : null;
      if (email.isNotEmpty && AuthNotifier.isDisposableEmail(email)) {
        _emailError = 'Please use a regular email address';
      }
      _passwordError = password.isEmpty ? 'Enter a password' : null;
      if (_isSignUp && password.isNotEmpty) {
        final complexityErr = AuthNotifier.validatePasswordComplexity(password);
        if (complexityErr != null) {
          _passwordError = complexityErr;
        }
      }
      if (_isSignUp) {
        if (confirm.isEmpty) {
          _confirmPasswordError = 'Confirm your password';
        } else if (confirm != password) {
          _confirmPasswordError = 'Passwords don\'t match';
        } else {
          _confirmPasswordError = null;
        }
      } else {
        _confirmPasswordError = null;
      }
    });

    if (_nameError != null ||
        _emailError != null ||
        _passwordError != null ||
        _confirmPasswordError != null) {
      return;
    }

    final authNotifier = ref.read(authProvider.notifier);

    if (_isSignUp) {
      // Step 1 of Sign Up: generate OTP
      final code = await authNotifier.generateRegistrationOtp(
        email: email,
        password: password,
        name: name,
        acceptedPrivacyPolicy: _acceptedPolicy,
      );
      if (code != null && mounted) {
        setState(() {
          _awaitingOtp = true;
          _currentOtpCode = code;
          _otpError = null;
          _otpController.clear();
        });
      }
    } else {
      // Log In
      final success = await authNotifier.signInWithEmail(email, password);
      if (success && mounted) {
        _navigateToApp();
      }
    }
  }

  Future<void> _verifyOtp() async {
    final code = _otpController.text.trim();
    if (code.length != 6) {
      setState(() => _otpError = 'Enter the 6-digit code');
      return;
    }

    final authNotifier = ref.read(authProvider.notifier);
    final success = await authNotifier.verifyOtpAndCompleteSignUp(code);
    if (success && mounted) {
      _navigateToApp();
    }
  }

  Future<void> _initGoogleSignIn() async {
    if (!_isGoogleSignInInitialized) {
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
  }

  Future<void> _handleGoogleSignIn() async {
    if (_isGoogleSigningIn) return;

    final isSupported =
        kIsWeb ||
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;

    if (!isSupported) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Google sign-in isn\'t available on this device.'),
          backgroundColor: GameTheme.accentGold,
        ),
      );
      return;
    }

    setState(() => _isGoogleSigningIn = true);

    try {
      await _initGoogleSignIn();

      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        if (mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Google sign-in isn\'t available right now.'),
              backgroundColor: GameTheme.accentGold,
            ),
          );
        }
        return;
      }

      final account = await GoogleSignIn.instance.authenticate();
      final success = await ref
          .read(authProvider.notifier)
          .signInWithGoogle(
            googleEmail: account.email,
            googleDisplayName: account.displayName ?? 'Pawkets user',
          );

      if (success && mounted) {
        _navigateToApp();
      }
    } on GoogleSignInException catch (e) {
      debugPrint(
        'GoogleSignInException code: ${e.code}, description: ${e.description}',
      );
      if (!mounted) return;

      // When the user intentionally dismisses the prompt, do not show an error banner
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return;
      }

      String message = 'Couldn\'t sign in with Google. Try again.';
      if (e.code == GoogleSignInExceptionCode.clientConfigurationError) {
        message = 'Google sign-in isn\'t set up correctly yet.';
      } else if (e.description != null && e.description!.isNotEmpty) {
        message = 'Google sign in error: ${e.description}';
      }

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: GameTheme.accentRuby,
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      debugPrint('Unhandled Google Sign In exception: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Couldn\'t sign in with Google. Please try again.'),
          backgroundColor: GameTheme.accentRuby,
          duration: const Duration(seconds: 4),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isGoogleSigningIn = false);
      }
    }
  }

  void _navigateToApp() {
    if (widget.isInitialAuth) {
      final storage = ref.read(storageServiceProvider);
      final hasSelectedStarterPet = storage.loadHasSelectedStarterPet();
      Widget destination;
      if (!hasSelectedStarterPet) {
        destination = const OnboardingFlowScreen();
      } else {
        destination = const MainNavigationScreen();
      }
      Navigator.of(context).pushReplacement(AppPageRoute(page: destination));
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _continueAsGuest() async {
    await ref.read(authProvider.notifier).continueAsGuest();
    if (mounted) {
      _navigateToApp();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark
        ? GameTheme.darkSurfaceCard
        : GameTheme.lightSurfaceCard;
    final borderColor = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.lightSurfaceBorder;
    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final textSecondary = isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header back button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (!widget.isInitialAuth)
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      onPressed: () => Navigator.pop(context),
                    )
                  else
                    const SizedBox(height: 32),
                  TextButton(
                    onPressed: _continueAsGuest,
                    child: const Text(
                      'Continue as guest',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: GameTheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Center(child: PawketsBrandLogo(size: 64, showShadow: true)),
              const SizedBox(height: 18),

              // Title
              Text(
                _isSignUp ? 'Create an account' : 'Welcome back',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 16),

              // Google Sign-In Option
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: (authState.isLoading || _isGoogleSigningIn)
                      ? null
                      : _handleGoogleSignIn,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: BorderSide(color: borderColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isGoogleSigningIn
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: GameTheme.primary,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const GoogleLogo(size: 20),
                            const SizedBox(width: 10),
                            Text(
                              'Continue with Google',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(child: Divider(color: borderColor, thickness: 0.8)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      'or',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: GameTheme.textMuted,
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: borderColor, thickness: 0.8)),
                ],
              ),
              const SizedBox(height: 16),

              // OTP Verification Step
              if (_awaitingOtp) ...[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Check your email',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'We sent a 6-digit code to ${_emailController.text.trim()}.',
                      style: TextStyle(fontSize: 13, color: textSecondary),
                    ),
                    if (_currentOtpCode != null) ...[
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () {
                          _otpController.text = _currentOtpCode!;
                          setState(() => _otpError = null);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: GameTheme.accentCyan.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: GameTheme.accentCyan.withValues(
                                alpha: 0.3,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.touch_app_outlined,
                                size: 14,
                                color: GameTheme.accentCyan,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Use code $_currentOtpCode',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: GameTheme.accentCyan,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    TextField(
                      controller: _otpController,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 6,
                        color: textPrimary,
                      ),
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        labelText: 'Code',
                        hintText: '123456',
                        floatingLabelBehavior: FloatingLabelBehavior.auto,
                        hintStyle: const TextStyle(
                          letterSpacing: 6,
                          color: GameTheme.textMuted,
                        ),
                        errorText: _otpError,
                        counterText: '',
                        filled: true,
                        fillColor: surfaceColor,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 16,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: authState.isLoading ? null : _verifyOtp,
                        child: authState.isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Verify and continue'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton(
                        onPressed: () => setState(() => _awaitingOtp = false),
                        child: const Text(
                          'Go back',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                // Mode Switcher Tabs
                Container(
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: borderColor),
                  ),
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () {
                            if (_isSignUp) {
                              setState(() {
                                _isSignUp = false;
                                _nameError = null;
                                _emailError = null;
                                _passwordError = null;
                                _confirmPasswordError = null;
                                _nameController.clear();
                                _emailController.clear();
                                _passwordController.clear();
                                _confirmPasswordController.clear();
                              });
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: !_isSignUp
                                  ? GameTheme.primary
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'Log in',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: !_isSignUp
                                    ? Colors.white
                                    : textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () {
                            if (!_isSignUp) {
                              setState(() {
                                _isSignUp = true;
                                _nameError = null;
                                _emailError = null;
                                _passwordError = null;
                                _confirmPasswordError = null;
                                _nameController.clear();
                                _emailController.clear();
                                _passwordController.clear();
                                _confirmPasswordController.clear();
                              });
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: _isSignUp
                                  ? GameTheme.primary
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'Sign up',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: _isSignUp ? Colors.white : textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Error banner if any
                if (authState.errorMessage != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: GameTheme.accentRuby.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: GameTheme.accentRuby.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      authState.errorMessage!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: GameTheme.accentRuby,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],

                // Form fields
                if (_isSignUp) ...[
                  TextField(
                    controller: _nameController,
                    textInputAction: TextInputAction.next,
                    onChanged: (val) {
                      if (_nameError != null && val.trim().isNotEmpty) {
                        setState(() => _nameError = null);
                      }
                    },
                    style: TextStyle(color: textPrimary),
                    decoration: InputDecoration(
                      labelText: 'Name',
                      hintText: 'Your name',
                      floatingLabelBehavior: FloatingLabelBehavior.auto,
                      hintStyle: const TextStyle(color: GameTheme.textMuted),
                      errorText: _nameError,
                      filled: true,
                      fillColor: surfaceColor,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 16,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: borderColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: _nameError != null
                              ? GameTheme.accentRuby
                              : borderColor,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: _nameError != null
                              ? GameTheme.accentRuby
                              : GameTheme.primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  onChanged: (val) {
                    if (_emailError != null && val.trim().isNotEmpty) {
                      setState(() => _emailError = null);
                    }
                  },
                  style: TextStyle(color: textPrimary),
                  decoration: InputDecoration(
                    labelText: 'Email',
                    hintText: 'name@example.com',
                    floatingLabelBehavior: FloatingLabelBehavior.auto,
                    hintStyle: const TextStyle(color: GameTheme.textMuted),
                    errorText: _emailError,
                    filled: true,
                    fillColor: surfaceColor,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: _emailError != null
                            ? GameTheme.accentRuby
                            : borderColor,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: _emailError != null
                            ? GameTheme.accentRuby
                            : GameTheme.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: _isSignUp
                      ? TextInputAction.next
                      : TextInputAction.done,
                  onSubmitted: (_) {
                    if (!_isSignUp) _submit();
                  },
                  onChanged: (val) {
                    if (_passwordError != null && val.isNotEmpty) {
                      setState(() => _passwordError = null);
                    }
                  },
                  style: TextStyle(color: textPrimary),
                  decoration: InputDecoration(
                    labelText: 'Password',
                    hintText: 'Password',
                    floatingLabelBehavior: FloatingLabelBehavior.auto,
                    hintStyle: const TextStyle(color: GameTheme.textMuted),
                    errorText: _passwordError,
                    filled: true,
                    fillColor: surfaceColor,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: GameTheme.textMuted,
                        size: 20,
                      ),
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: _passwordError != null
                            ? GameTheme.accentRuby
                            : borderColor,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: _passwordError != null
                            ? GameTheme.accentRuby
                            : GameTheme.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),

                if (_isSignUp) ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: _confirmPasswordController,
                    obscureText: _obscureConfirm,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    onChanged: (val) {
                      if (_confirmPasswordError != null && val.isNotEmpty) {
                        setState(() => _confirmPasswordError = null);
                      }
                    },
                    style: TextStyle(color: textPrimary),
                    decoration: InputDecoration(
                      labelText: 'Confirm password',
                      hintText: 'Password again',
                      floatingLabelBehavior: FloatingLabelBehavior.auto,
                      hintStyle: const TextStyle(color: GameTheme.textMuted),
                      errorText: _confirmPasswordError,
                      filled: true,
                      fillColor: surfaceColor,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 16,
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirm
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: GameTheme.textMuted,
                          size: 20,
                        ),
                        onPressed: () {
                          setState(() => _obscureConfirm = !_obscureConfirm);
                        },
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: borderColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: _confirmPasswordError != null
                              ? GameTheme.accentRuby
                              : borderColor,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: _confirmPasswordError != null
                              ? GameTheme.accentRuby
                              : GameTheme.primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ],
                // Privacy Policy and Terms Acceptance for Sign Up
                if (_isSignUp) ...[
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: Checkbox(
                          value: _acceptedPolicy,
                          activeColor: GameTheme.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                          onChanged: (val) {
                            setState(() {
                              _acceptedPolicy = val ?? false;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'I accept the ',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: textSecondary,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  AppPageRoute(
                                    page: const TermsOfServicePage(),
                                  ),
                                );
                              },
                              child: const Text(
                                'Terms of Service',
                                style: TextStyle(
                                  fontSize: 12.5,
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
                                color: textSecondary,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  AppPageRoute(page: const PrivacyPolicyPage()),
                                );
                              },
                              child: const Text(
                                'Privacy Policy',
                                style: TextStyle(
                                  fontSize: 12.5,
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
                ],
                const SizedBox(height: 24),

                // Submit Button (Log In or Send Verification Code)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: authState.isLoading ? null : _submit,
                    child: authState.isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(_isSignUp ? 'Create account' : 'Log in'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
