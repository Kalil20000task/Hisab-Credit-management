// lib/screens/shared/app_tutorial_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/app_state.dart';

class AppTutorialScreen extends StatefulWidget {
  final VoidCallback onDone;
  const AppTutorialScreen({super.key, required this.onDone});

  @override
  State<AppTutorialScreen> createState() => _AppTutorialScreenState();
}

class _AppTutorialScreenState extends State<AppTutorialScreen>
    with TickerProviderStateMixin {
  final _ctrl = PageController();
  int _page = 0;
  late AnimationController _heroAnim;
  late Animation<double> _heroScale;
  late Animation<double> _heroFade;

  // Icons and colors stay constant; text comes from LangProvider
  static const _stepMeta = [
    (
      color: AppTheme.primary,
      secondColor: AppTheme.primaryDark,
      icon: Icons.person_add_alt_1_rounded,
      badgeKey: 'tut_step1_badge',
      titleKey: 'tut_step1_title',
      bodyKey: 'tut_step1_body',
      floatingIcons: [
        _FloatingIcon(Icons.people_rounded, 0.12, 0.18),
        _FloatingIcon(Icons.phone_rounded, 0.78, 0.12),
        _FloatingIcon(Icons.store_rounded, 0.08, 0.72),
        _FloatingIcon(Icons.person_outline, 0.82, 0.68),
      ],
    ),
    (
      color: Color(0xFFE53935),
      secondColor: Color(0xFFB71C1C),
      icon: Icons.receipt_long_rounded,
      badgeKey: 'tut_step2_badge',
      titleKey: 'tut_step2_title',
      bodyKey: 'tut_step2_body',
      floatingIcons: [
        _FloatingIcon(Icons.arrow_upward_rounded, 0.12, 0.20),
        _FloatingIcon(Icons.arrow_downward_rounded, 0.78, 0.14),
        _FloatingIcon(Icons.account_balance_wallet_outlined, 0.10, 0.70),
        _FloatingIcon(Icons.attach_money_rounded, 0.80, 0.65),
      ],
    ),
    (
      color: Color(0xFF25D366),
      secondColor: Color(0xFF128C7E),
      icon: Icons.send_rounded,
      badgeKey: 'tut_step3_badge',
      titleKey: 'tut_step3_title',
      bodyKey: 'tut_step3_body',
      floatingIcons: [
        _FloatingIcon(Icons.chat_bubble_outline_rounded, 0.10, 0.18),
        _FloatingIcon(Icons.smartphone_rounded, 0.80, 0.12),
        _FloatingIcon(Icons.check_circle_outline, 0.08, 0.72),
        _FloatingIcon(Icons.notifications_outlined, 0.82, 0.66),
      ],
    ),
    (
      color: Color(0xFFF59E0B),
      secondColor: Color(0xFFD97706),
      icon: Icons.notifications_active_rounded,
      badgeKey: 'tut_step4_badge',
      titleKey: 'tut_step4_title',
      bodyKey: 'tut_step4_body',
      floatingIcons: [
        _FloatingIcon(Icons.warning_amber_rounded, 0.10, 0.18),
        _FloatingIcon(Icons.schedule_rounded, 0.80, 0.14),
        _FloatingIcon(Icons.trending_up_rounded, 0.08, 0.70),
        _FloatingIcon(Icons.campaign_outlined, 0.82, 0.66),
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _heroAnim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _heroScale =
        Tween<double>(begin: 0.7, end: 1.0).animate(CurvedAnimation(
      parent: _heroAnim,
      curve: Curves.easeOutBack,
    ));
    _heroFade =
        Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(
      parent: _heroAnim,
      curve: Curves.easeOut,
    ));
    _heroAnim.forward();
  }

  @override
  void dispose() {
    _heroAnim.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  void _next(int total) {
    if (_page < total - 1) {
      _heroAnim.reset();
      _ctrl.nextPage(
          duration: const Duration(milliseconds: 380), curve: Curves.easeInOut);
      setState(() => _page++);
      _heroAnim.forward();
    } else {
      widget.onDone();
    }
  }

  void _skip() => widget.onDone();

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangProvider>();
    final meta = _stepMeta[_page];
    final total = _stepMeta.length;
    final isLast = _page == total - 1;

    // Build translated step for the hero card (needs title/body for _HeroCard is unused — only color/icon/floatingIcons matter there)
    final step = _TutorialStep(
      color: meta.color,
      secondColor: meta.secondColor,
      icon: meta.icon,
      badge: lang.t(meta.badgeKey),
      title: lang.t(meta.titleKey),
      body: lang.t(meta.bodyKey),
      floatingIcons: meta.floatingIcons,
    );

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(children: [
          // ── Top bar: dots + skip ─────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 16, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _DotIndicator(count: total, current: _page, color: step.color),
                TextButton(
                  onPressed: _skip,
                  style: TextButton.styleFrom(foregroundColor: Colors.grey.shade500),
                  child: Text(lang.t('tut_skip'), style: const TextStyle(fontSize: 14)),
                ),
              ],
            ),
          ),

          // ── Hero section ─────────────────────────────────
          Expanded(
            flex: 5,
            child: PageView.builder(
              controller: _ctrl,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: total,
              itemBuilder: (_, i) => _HeroCard(
                step: _TutorialStep(
                  color: _stepMeta[i].color,
                  secondColor: _stepMeta[i].secondColor,
                  icon: _stepMeta[i].icon,
                  badge: '', title: '', body: '',
                  floatingIcons: _stepMeta[i].floatingIcons,
                ),
                scaleAnim: _heroScale,
                fadeAnim: _heroFade,
              ),
            ),
          ),

          // ── Text content ─────────────────────────────────
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 8, 28, 0),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Column(
                  key: ValueKey(_page),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: step.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        step.badge,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: step.color,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      step.title,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A2E),
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      step.body,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Button ───────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 16, 28, 28),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: () => _next(total),
                style: ElevatedButton.styleFrom(
                  backgroundColor: step.color,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      isLast ? lang.t('tut_get_started') : lang.t('tut_next'),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 8),
                    Icon(isLast
                        ? Icons.rocket_launch_rounded
                        : Icons.arrow_forward_rounded),
                  ],
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

// ── Hero card with gradient + floating icons + main icon ──
class _HeroCard extends StatelessWidget {
  final _TutorialStep step;
  final Animation<double> scaleAnim;
  final Animation<double> fadeAnim;
  const _HeroCard(
      {required this.step, required this.scaleAnim, required this.fadeAnim});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [step.color, step.secondColor],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              // Decorative circles
              ..._circles(),
              // Floating feature icons
              ...step.floatingIcons.map((fi) => _FloatingIconWidget(fi: fi)),
              // Main icon (animated)
              Center(
                child: FadeTransition(
                  opacity: fadeAnim,
                  child: ScaleTransition(
                    scale: scaleAnim,
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.25),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 30,
                            offset: const Offset(0, 10),
                          )
                        ],
                      ),
                      child: Icon(step.icon, color: Colors.white, size: 52),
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

  List<Widget> _circles() => [
        _circle(0.65, 0.55, 180, 0.08),
        _circle(-0.15, 0.15, 160, 0.10),
        _circle(0.80, -0.10, 130, 0.07),
        _circle(-0.05, 0.75, 100, 0.09),
        _circle(0.55, 0.80, 80, 0.07),
      ];

  Widget _circle(
          double alignX, double alignY, double size, double opacity) =>
      Align(
        alignment: Alignment(alignX, alignY),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: opacity),
          ),
        ),
      );
}

class _FloatingIconWidget extends StatelessWidget {
  final _FloatingIcon fi;
  const _FloatingIconWidget({required this.fi});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: MediaQuery.of(context).size.width * fi.x - 24,
      top: (MediaQuery.of(context).size.height * 0.35) * fi.y,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          shape: BoxShape.circle,
        ),
        child: Icon(fi.icon, color: Colors.white.withValues(alpha: 0.6), size: 18),
      ),
    );
  }
}

// ── Dot indicator ─────────────────────────────────────────
class _DotIndicator extends StatelessWidget {
  final int count;
  final int current;
  final Color color;
  const _DotIndicator(
      {required this.count, required this.current, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(count, (i) {
        final active = i == current;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.only(right: 6),
          width: active ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: active ? color : color.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}

// ── Data models ───────────────────────────────────────────
class _TutorialStep {
  final Color color;
  final Color secondColor;
  final IconData icon;
  final String title;
  final String body;
  final String badge;
  final List<_FloatingIcon> floatingIcons;
  const _TutorialStep({
    required this.color, required this.secondColor, required this.icon,
    required this.title, required this.body, required this.badge,
    required this.floatingIcons,
  });
}

class _FloatingIcon {
  final IconData icon;
  final double x; // 0–1 relative
  final double y; // 0–1 relative
  const _FloatingIcon(this.icon, this.x, this.y);
}
