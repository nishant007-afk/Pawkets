import 'package:flutter/material.dart';

import '../../core/security/security_utils.dart';
import '../../core/theme/game_theme.dart';
import '../../services/email_service.dart';
import '../../services/feedback_service.dart';

class ContactPage extends StatefulWidget {
  const ContactPage({super.key});

  @override
  State<ContactPage> createState() => _ContactPageState();
}

class _ContactPageState extends State<ContactPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _subjectController;
  late final TextEditingController _messageController;

  String _selectedTopic = 'Support & Help';
  bool _isSending = false;
  String? _emailError;
  String? _messageError;

  final List<String> _topics = [
    'Support & Help',
    'Bug Report',
    'Feature Suggestion',
    'Account & Cloud Vault',
    'Partnership & Inquiries',
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _emailController = TextEditingController();
    _subjectController = TextEditingController();
    _messageController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final email = _emailController.text.trim();
    final cleanName = SecurityUtils.sanitizeText(
      _nameController.text,
      maxLength: 50,
    );
    final cleanTopic = SecurityUtils.sanitizeText(
      _selectedTopic,
      maxLength: 50,
    );
    final message = SecurityUtils.sanitizeText(
      _messageController.text,
      maxLength: 1000,
    );

    setState(() {
      _emailError = !SecurityUtils.isValidEmail(email)
          ? 'Please enter a valid email address'
          : null;
      _messageError = (message.isEmpty) ? 'Please enter your message' : null;
    });

    if (_emailError != null || _messageError != null) {
      FeedbackService.lightTap();
      return;
    }

    FeedbackService.lightTap();
    setState(() => _isSending = true);

    EmailService.sendSupportMessage(
      userEmail: email,
      userName: cleanName.isNotEmpty ? cleanName : 'Adventurer',
      topic: cleanTopic,
      message: message,
    ).then((success) {
      if (!mounted) return;
      setState(() => _isSending = false);
      FeedbackService.habitCompleted();

      GameTheme.showSmoothDialog(
        context: context,
        builder: (ctx) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          return AlertDialog(
            backgroundColor: isDark
                ? GameTheme.darkSurfaceCard
                : GameTheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(GameRadius.xl),
            ),
            title: Row(
              children: [
                Icon(
                  success
                      ? Icons.mark_email_read_rounded
                      : Icons.info_outline_rounded,
                  color: success ? GameTheme.primary : GameTheme.accentGold,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                  success ? 'Message Dispatched' : 'Message Received',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                  ),
                ),
              ],
            ),
            content: Text(
              success
                  ? 'Your support ticket has been sent to our team via Brevo. We will reply to $email shortly.'
                  : 'Thank you for contacting Pawkets Support. We will review your inquiry and follow up at $email.',
              style: TextStyle(
                fontSize: 13,
                color: isDark
                    ? GameTheme.darkTextSecondary
                    : GameTheme.lightTextSecondary,
                height: 1.4,
              ),
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                child: const Text('Done'),
              ),
            ],
          );
        },
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? GameTheme.darkBackground : GameTheme.canvas;
    final surfaceColor = isDark ? GameTheme.darkSurfaceCard : GameTheme.surface;
    final borderColor = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.surfaceBorder;
    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final textSecondary = isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;
    final textMuted = isDark
        ? GameTheme.darkTextMuted
        : GameTheme.lightTextMuted;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: textPrimary),
          tooltip: 'Back',
          onPressed: () {
            FeedbackService.lightTap();
            Navigator.pop(context);
          },
        ),
        title: Text(
          'Contact & Support',
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            20,
            10,
            20,
            28 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Support Header (Flat, card-free)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'How can we help?',
                      style: TextStyle(
                        fontFamily: GameTextStyles.displayFamily,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Reach out for support, feedback, or data requests. We reply directly to your email.',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 13.5,
                        color: textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Text(
                'TOPIC',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(GameRadius.md),
                  border: Border.all(color: borderColor),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedTopic,
                    isExpanded: true,
                    dropdownColor: surfaceColor,
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      color: textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    items: _topics.map((t) {
                      return DropdownMenuItem(value: t, child: Text(t));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedTopic = val);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Text(
                'YOUR NAME (OPTIONAL)',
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
                scrollPadding: const EdgeInsets.only(bottom: 140),
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                style: TextStyle(color: textPrimary),
                decoration: InputDecoration(
                  labelText: 'Your name (optional)',
                  hintText: 'e.g., Aria',
                  hintStyle: TextStyle(color: textMuted),
                  filled: true,
                  fillColor: surfaceColor,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(GameRadius.md),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(GameRadius.md),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(GameRadius.md),
                    borderSide: const BorderSide(
                      color: GameTheme.primary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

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
                scrollPadding: const EdgeInsets.only(bottom: 140),
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                style: TextStyle(color: textPrimary),
                onChanged: (val) {
                  if (_emailError != null && val.trim().isNotEmpty) {
                    setState(() => _emailError = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Email address',
                  hintText: 'your-email@example.com',
                  hintStyle: TextStyle(color: textMuted),
                  errorText: _emailError,
                  filled: true,
                  fillColor: surfaceColor,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(GameRadius.md),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(GameRadius.md),
                    borderSide: BorderSide(
                      color: _emailError != null
                          ? GameTheme.accentRuby
                          : borderColor,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(GameRadius.md),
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

              Text(
                'MESSAGE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _messageController,
                scrollPadding: const EdgeInsets.only(bottom: 140),
                maxLines: 5,
                textInputAction: TextInputAction.newline,
                style: TextStyle(color: textPrimary),
                onChanged: (val) {
                  if (_messageError != null && val.trim().isNotEmpty) {
                    setState(() => _messageError = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Message',
                  hintText: 'Describe your issue, suggestion, or question in detail...',
                  hintStyle: TextStyle(color: textMuted),
                  errorText: _messageError,
                  filled: true,
                  fillColor: surfaceColor,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(GameRadius.md),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(GameRadius.md),
                    borderSide: BorderSide(
                      color: _messageError != null
                          ? GameTheme.accentRuby
                          : borderColor,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(GameRadius.md),
                    borderSide: BorderSide(
                      color: _messageError != null
                          ? GameTheme.accentRuby
                          : GameTheme.primary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSending ? null : _sendMessage,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GameTheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(GameRadius.md),
                    ),
                  ),
                  child: _isSending
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Send Message',
                          style: TextStyle(
                            fontFamily: GameTextStyles.bodyFamily,
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
