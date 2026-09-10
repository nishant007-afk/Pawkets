import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/game_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/app_providers.dart';
import 'main_navigation_screen.dart';
import 'tutorial_page.dart';
import 'privacy_policy_page.dart';
import 'terms_of_service_page.dart';
import '../widgets/pawkets_brand_logo.dart';

class AuthPage extends ConsumerStatefulWidget {
  final bool isInitialAuth;

  const AuthPage({
    super.key,
    this.isInitialAuth = false,
  });

  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage> {
  bool _isSignUp = false;
  bool _acceptedPolicy = false;
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  late final TextEditingController _confirmPasswordController;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmPasswordError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmPasswordController.text;

    setState(() {
      _nameError = (_isSignUp && name.isEmpty) ? 'Adventurer name is required' : null;
      _emailError = email.isEmpty ? 'Email address is required' : null;
      _passwordError = password.isEmpty ? 'Password is required' : null;
      if (_isSignUp) {
        if (confirm.isEmpty) {
          _confirmPasswordError = 'Please confirm your password';
        } else if (confirm != password) {
          _confirmPasswordError = 'Passwords do not match';
        } else {
          _confirmPasswordError = null;
        }
      } else {
        _confirmPasswordError = null;
      }
    });

    if (_nameError != null || _emailError != null || _passwordError != null || _confirmPasswordError != null) {
      return;
    }

    final authNotifier = ref.read(authProvider.notifier);
    bool success = false;

    if (_isSignUp) {
      success = await authNotifier.signUpWithEmail(
        email,
        password,
        name,
        acceptedPrivacyPolicy: _acceptedPolicy,
      );
    } else {
      success = await authNotifier.signInWithEmail(
        email,
        password,
      );
    }

    if (success && mounted) {
      if (widget.isInitialAuth) {
        final hasSeenTutorial = ref.read(storageServiceProvider).loadHasSeenTutorial();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => hasSeenTutorial
                ? const MainNavigationScreen()
                : const TutorialPage(isReplay: false),
          ),
        );
      } else {
        Navigator.pop(context);
      }
    }
  }

  Future<void> _continueAsGuest() async {
    await ref.read(authProvider.notifier).continueAsGuest();
    if (mounted) {
      if (widget.isInitialAuth) {
        final hasSeenTutorial = ref.read(storageServiceProvider).loadHasSeenTutorial();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => hasSeenTutorial
                ? const MainNavigationScreen()
                : const TutorialPage(isReplay: false),
          ),
        );
      } else {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard;
    final borderColor = isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder;
    final textPrimary = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final textSecondary = isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;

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
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                      onPressed: () => Navigator.pop(context),
                    )
                  else
                    const SizedBox(height: 32),
                  TextButton(
                    onPressed: _continueAsGuest,
                    child: const Text(
                      'Continue as Guest',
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
              const Center(
                child: PawketsBrandLogo(
                  size: 64,
                  showShadow: true,
                ),
              ),
              const SizedBox(height: 18),

              // Title and Description
              Text(
                _isSignUp ? 'Create Account' : 'Welcome Back',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _isSignUp
                    ? 'Sync your habits, streak shields, and pet progress across devices.'
                    : 'Sign in to access your synchronized habits and companion data.',
                style: TextStyle(
                  fontSize: 14,
                  color: textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),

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
                              _confirmPasswordController.clear();
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: !_isSignUp ? GameTheme.primary : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Log In',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: !_isSignUp ? Colors.white : textSecondary,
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
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _isSignUp ? GameTheme.primary : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Create Account',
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
                Text(
                  'ADVENTURER NAME',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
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
                    hintText: 'e.g., Mountain Climber',
                    hintStyle: const TextStyle(color: GameTheme.textMuted),
                    errorText: _nameError,
                    filled: true,
                    fillColor: surfaceColor,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: _nameError != null ? GameTheme.accentRuby : borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: _nameError != null ? GameTheme.accentRuby : GameTheme.primary, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              Text(
                'EMAIL ADDRESS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: textSecondary,
                ),
              ),
              const SizedBox(height: 8),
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
                  hintText: 'you@example.com',
                  hintStyle: const TextStyle(color: GameTheme.textMuted),
                  errorText: _emailError,
                  filled: true,
                  fillColor: surfaceColor,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: _emailError != null ? GameTheme.accentRuby : borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: _emailError != null ? GameTheme.accentRuby : GameTheme.primary, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Text(
                'PASSWORD',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: _isSignUp ? TextInputAction.next : TextInputAction.done,
                onSubmitted: _isSignUp ? null : (_) => _submit(),
                onChanged: (val) {
                  if (_passwordError != null && val.isNotEmpty) {
                    setState(() => _passwordError = null);
                  }
                },
                style: TextStyle(color: textPrimary),
                decoration: InputDecoration(
                  hintText: 'Minimum 6 characters',
                  hintStyle: const TextStyle(color: GameTheme.textMuted),
                  errorText: _passwordError,
                  filled: true,
                  fillColor: surfaceColor,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                      size: 18,
                      color: textSecondary,
                    ),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: _passwordError != null ? GameTheme.accentRuby : borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: _passwordError != null ? GameTheme.accentRuby : GameTheme.primary, width: 1.5),
                  ),
                ),
              ),
              // Confirm password field - only shown during sign-up
              if (_isSignUp) ...[
                const SizedBox(height: 14),
                Text(
                  'CONFIRM PASSWORD',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _confirmPasswordController,
                  obscureText: _obscureConfirm,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  onChanged: (val) {
                    if (_confirmPasswordError != null) {
                      setState(() => _confirmPasswordError = null);
                    }
                  },
                  style: TextStyle(color: textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Re-enter your password',
                    hintStyle: const TextStyle(color: GameTheme.textMuted),
                    errorText: _confirmPasswordError,
                    filled: true,
                    fillColor: surfaceColor,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirm ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                        size: 18,
                        color: textSecondary,
                      ),
                      onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: _confirmPasswordError != null ? GameTheme.accentRuby : borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: _confirmPasswordError != null ? GameTheme.accentRuby : GameTheme.primary, width: 1.5),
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
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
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
                                MaterialPageRoute(builder: (_) => const TermsOfServicePage()),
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
                                MaterialPageRoute(builder: (_) => const PrivacyPolicyPage()),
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

              // Submit Button (Log In or Create Account)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: authState.isLoading ? null : _submit,
                  child: authState.isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(_isSignUp ? 'CREATE ACCOUNT' : 'LOG IN'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
