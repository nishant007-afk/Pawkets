import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';
import '../../services/adventure_service.dart';
import '../../services/feedback_service.dart';

/// Shows when pet returns from adventure with a discovery.
class AdventureDiscoveryDialog extends StatefulWidget {
  final AdventureDiscovery discovery;
  final String petName;
  final String flavorText;
  final VoidCallback onDismiss;

  const AdventureDiscoveryDialog({
    super.key,
    required this.discovery,
    required this.petName,
    required this.flavorText,
    required this.onDismiss,
  });

  @override
  State<AdventureDiscoveryDialog> createState() =>
      _AdventureDiscoveryDialogState();
}

class _AdventureDiscoveryDialogState extends State<AdventureDiscoveryDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    FeedbackService.levelUp();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _scaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: GameMotion.emphasized,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));

    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reduced motion: show the finished dialog instead of the 600ms
    // scale-and-fade entrance.
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color get _typeColor {
    return switch (widget.discovery.type) {
      AdventureDiscoveryType.rare => const Color(0xFFD4A843),
      AdventureDiscoveryType.cosmetic => const Color(0xFF8B5CF6),
      AdventureDiscoveryType.memory => GameTheme.primary,
      AdventureDiscoveryType.treat => GameTheme.accentGold,
    };
  }

  IconData get _typeIcon {
    return switch (widget.discovery.type) {
      AdventureDiscoveryType.rare => Icons.auto_awesome_rounded,
      AdventureDiscoveryType.cosmetic => Icons.palette_outlined,
      AdventureDiscoveryType.memory => Icons.photo_library_outlined,
      AdventureDiscoveryType.treat => Icons.bakery_dining_rounded,
    };
  }

  String get _typeLabel {
    return switch (widget.discovery.type) {
      AdventureDiscoveryType.rare => 'Rare Find!',
      AdventureDiscoveryType.cosmetic => 'New Accessory!',
      AdventureDiscoveryType.memory => 'A Memory!',
      AdventureDiscoveryType.treat => 'A Treat!',
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Opacity(
              opacity: _fadeAnimation.value,
              child: Container(
                margin: const EdgeInsets.all(24),
                padding: EdgeInsets.all(
                  MediaQuery.of(context).size.width < 360 ? 20 : 28,
                ),
                decoration: BoxDecoration(
                  color: GameTheme.surfaceOf(isDark),
                  borderRadius: BorderRadius.circular(GameRadius.xxl),
                  border: Border.all(
                    color: _typeColor.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                // Max-height + scroll for landscape/split-screen instead
                // of a non-scrollable Column that overflows short screens.
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.85,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${widget.petName} found something!',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: GameTheme.textSecondaryOf(isDark),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: _typeColor.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _typeColor.withValues(alpha: 0.35),
                          width: 2,
                        ),
                      ),
                      child: Icon(_typeIcon, size: 32, color: _typeColor),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _typeColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(GameRadius.pill),
                      ),
                      child: Text(
                        _typeLabel,
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _typeColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.discovery.name,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: GameTextStyles.displayFamily,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: GameTheme.textPrimaryOf(isDark),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.discovery.description,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 14,
                        height: 1.5,
                        color: isDark
                            ? GameTheme.darkTextSecondary
                            : GameTheme.lightTextSecondary,
                      ),
                    ),
                    if (widget.discovery.xpBonus > 0) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: GameTheme.accentGold.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(GameRadius.sm),
                        ),
                        child: Text(
                          '+${widget.discovery.xpBonus} bonus points',
                          style: const TextStyle(
                            fontFamily: GameTextStyles.monoFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: GameTheme.accentGold,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      widget.flavorText,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: isDark
                            ? GameTheme.darkTextMuted
                            : GameTheme.lightTextMuted,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Semantics(
                      button: true,
                      label: 'Nice',
                      child: GestureDetector(
                      onTap: () {
                        FeedbackService.lightTap();
                        widget.onDismiss();
                      },
                      child: Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(minHeight: 48),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: _typeColor,
                          borderRadius: BorderRadius.circular(GameRadius.lg),
                        ),
                        child: const Text(
                          'Nice!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: GameTextStyles.bodyFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    ),
                  ],
                ),
                ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
