import 'package:flutter/material.dart';
import 'package:partpulse/theme/app_theme.dart';
import 'package:partpulse/core/utils/responsive.dart';
import 'package:partpulse/core/utils/animations.dart';
import 'package:provider/provider.dart';
import 'package:partpulse/state/app_state.dart';
import 'package:partpulse/widgets/ui_helpers.dart';
import 'role_selection_screen.dart';
import 'profile_setup_screen.dart';

// ============================================================
// SPLASH SCREEN - REDESIGNED (Fully Fixed)
// ============================================================
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOutBack),
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.3, 0.7, curve: Curves.easeOutCubic),
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.bg,
              AppColors.surface,
              AppColors.surface2,
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              children: [
                // ============================================================
                // TOP SECTION - Brand Identity
                // ============================================================
                const Spacer(flex: 1),

                FadeTransition(
                  opacity: _fadeAnimation,
                  child: ScaleTransition(
                    scale: _scaleAnimation,
                    child: Column(
                      children: [
                        // Logo
                        Image.asset(
                          AppColors.isDark ? 'assets/icons/logop_dark.png' : 'assets/icons/logop.png',
                          width: 220,
                          height: 220,
                          errorBuilder: (context, error, stackTrace) {
                            return const Icon(
                              Icons.bolt_rounded,
                              size: 48,
                              color: Colors.white,
                            );
                          },
                        ),
                        const SizedBox(height: 0),

                        // Refined Tagline with Bold Keywords in BLACK
                        Transform.translate(
                          offset: const Offset(0, -30),
                          child: RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: TextStyle(
                              fontSize: 16,
                              color: AppColors.text3,
                              height: 1.6,
                              letterSpacing: 0.2,
                            ),
                            children: [
                              const TextSpan(text: 'Post what you need. '),
                              TextSpan(
                                text: 'Vendors ',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.text,
                                ),
                              ),
                              const TextSpan(text: 'compete for your '),
                              TextSpan(
                                text: 'business.',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.text,
                                ),
                              ),
                            ],
                          ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                // ============================================================
                // MIDDLE SECTION - Feature Rows (plain text, not cards)
                // ============================================================
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: Column(
                      children: [
                        _buildFeatureRow(
                          icon: Icons.campaign_rounded,
                          title: 'Post Your Need',
                          description: 'Describe your project in minutes',
                        ),
                        const SizedBox(height: 18),
                        _buildFeatureRow(
                          icon: Icons.handshake_rounded,
                          title: 'Vendors Compete',
                          description: 'Get competitive bids from professionals',
                        ),
                      ],
                    ),
                  ),
                ),

                const Spacer(flex: 2),

                // ============================================================
                // BOTTOM SECTION - Google Button
                // ============================================================
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: Column(
                    children: [
                      // Google Sign In Button - White Background
                      Container(
                        width: double.infinity,
                        height: 58,
                        decoration: BoxDecoration(
                          color: AppColors.isDark ? AppColors.surface : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.border2,
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => _continue(context),
                            borderRadius: BorderRadius.circular(16),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Google "G" Logo - Real Asset
                                _signingIn
                                    ? SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.accent),
                                      )
                                    : _buildGoogleLogo(),
                                const SizedBox(width: 14),
                                Text(
                                  'Continue with Google',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.text,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Trust Badge - FIXED OVERFLOW
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: AppColors.green,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.green.withOpacity(0.3),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              size: 13,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            'Verified real identities only',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.text3,
                              letterSpacing: 0.2,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 14,
                            color: AppColors.border,
                          ),
                          Text(
                            'No anonymous users',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.text3,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Footer Links
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 4,
                        children: [
                          _buildFooterLink('Terms'),
                          Container(
                            width: 1,
                            height: 12,
                            color: AppColors.border,
                          ),
                          _buildFooterLink('Privacy'),
                          Container(
                            width: 1,
                            height: 12,
                            color: AppColors.border,
                          ),
                          _buildFooterLink('Support'),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // GOOGLE LOGO - Real Asset (Local Image)
  // ============================================================
  Widget _buildGoogleLogo() {
    return Image.asset(
      'assets/icons/google_logo.jpg',
      width: 26,
      height: 26,
      errorBuilder: (context, error, stackTrace) {
        return const Icon(Icons.g_mobiledata, size: 50, color: Color(0xFF4285F4));
      },
    );
  }

  // ============================================================
  // FEATURE ROW - Plain text, no card look (not clickable, doesn't
  // pretend to be). Just an icon + title + description in a row.
  // ============================================================
  Widget _buildFeatureRow({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 22,
          color: AppColors.accent,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.text3,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // FOOTER LINK
  // ============================================================
  Widget _buildFooterLink(String text) {
    return TextButton(
      onPressed: () {},
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: AppColors.text3,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  // ============================================================
  // NAVIGATION
  // ============================================================
  bool _signingIn = false;

  /// Google sign-in -> (first time) profile setup -> role selection.
  Future<void> _continue(BuildContext context) async {
    if (_signingIn) return;
    final state = context.read<AppState>();
    setState(() => _signingIn = true);
    try {
      if (!state.isSignedIn) {
        final notice = await state.signInWithGoogle();
        if (notice != null && context.mounted) showInfo(context, notice);
      } else {
        await state.loadSession();
      }
      if (!context.mounted) return;
      final next = (state.profile?.isComplete ?? false)
          ? const RoleSelectionScreen()
          : const ProfileSetupScreen();
      Navigator.of(context).push(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => next,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final tween = Tween(begin: const Offset(0.0, 1.0), end: Offset.zero)
                .chain(CurveTween(curve: Curves.easeOutQuart));
            return SlideTransition(position: animation.drive(tween), child: child);
          },
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );
    } catch (e) {
      if (context.mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _signingIn = false);
    }
  }
}
