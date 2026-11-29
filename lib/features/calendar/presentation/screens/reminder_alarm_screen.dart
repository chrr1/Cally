import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Full-screen Reminder / Alarm overlay screen.
/// Designed to appear over lockscreen / when reminder triggers,
/// matching the purple gradient aesthetic with Dismiss (✕), Complete (✓), and Snooze controls.
class ReminderAlarmScreen extends StatefulWidget {
  final String title;
  final String time;
  final String alertMode; // 'Hening', 'Berbunyi', 'Bergetar'
  final VoidCallback? onDismiss;
  final VoidCallback? onComplete;
  final ValueChanged<int>? onSnooze;
  final VoidCallback? onDelete;

  const ReminderAlarmScreen({
    super.key,
    required this.title,
    required this.time,
    this.alertMode = 'Hening',
    this.onDismiss,
    this.onComplete,
    this.onSnooze,
    this.onDelete,
  });

  @override
  State<ReminderAlarmScreen> createState() => _ReminderAlarmScreenState();
}

class _ReminderAlarmScreenState extends State<ReminderAlarmScreen>
    with SingleTickerProviderStateMixin {
  int _snoozeMinutes = 15;
  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();

    // Subtle entrance animation
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );

    _scaleAnim = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: Curves.easeOutCubic,
      ),
    );

    _animController.forward();

    // Trigger alert sound or vibration based on alertMode
    if (widget.alertMode == 'Bergetar') {
      HapticFeedback.vibrate();
    } else if (widget.alertMode == 'Berbunyi') {
      SystemSound.play(SystemSoundType.alert);
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _handleDismiss() {
    HapticFeedback.lightImpact();
    widget.onDismiss?.call();
    Navigator.of(context).maybePop();
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E2433),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Hapus Pengingat?', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: const Text('Pengingat ini akan dihapus dari kalender dan database.', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: Colors.white60)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              widget.onDelete?.call();
              Navigator.of(context).maybePop();
            },
            child: const Text('Hapus', style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _handleComplete() {
    HapticFeedback.mediumImpact();
    widget.onComplete?.call();
    Navigator.of(context).maybePop();
  }

  void _handleSnooze() {
    HapticFeedback.lightImpact();
    widget.onSnooze?.call(_snoozeMinutes);
    Navigator.of(context).maybePop();
  }

  void _increaseSnooze() {
    HapticFeedback.selectionClick();
    setState(() {
      if (_snoozeMinutes < 60) {
        _snoozeMinutes += 5;
      }
    });
  }

  void _decreaseSnooze() {
    HapticFeedback.selectionClick();
    setState(() {
      if (_snoozeMinutes > 5) {
        _snoozeMinutes -= 5;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF28105B), // Deep royal purple at top
                Color(0xFF3B187E),
                Color(0xFF5221A8),
                Color(0xFF672BC8), // Vibrant violet at bottom
              ],
              stops: [0.0, 0.35, 0.70, 1.0],
            ),
          ),
          child: SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: ScaleTransition(
                scale: _scaleAnim,
                child: Column(
                  children: [
                    // Top Bar: Back & Delete
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            onPressed: _handleDismiss,
                            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                          ),
                          if (widget.onDelete != null)
                            IconButton(
                              onPressed: _confirmDelete,
                              icon: const Icon(Icons.delete_outline_rounded, color: Colors.white70, size: 24),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Title
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Text(
                        widget.title,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: -0.4,
                          height: 1.2,
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Time
                    Text(
                      widget.time,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w400,
                        color: Colors.white.withValues(alpha: 0.88),
                        letterSpacing: 0.2,
                      ),
                    ),

                    const Spacer(),

                    // Action buttons (Dismiss ✕ & Complete ✓)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 56),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Tombol Silang (✕) — Abaikan
                          _buildDismissButton(),

                          // Tombol Centang (✓) — Selesai
                          _buildCompleteButton(),
                        ],
                      ),
                    ),

                    const SizedBox(height: 52),

                    // Snooze row (- [Snooze X menit] +)
                    _buildSnoozeRow(),

                    const SizedBox(height: 36),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Tombol ✕ (Abaikan): Lingkaran putih bersih dengan icon ungu dan halo glow
  Widget _buildDismissButton() {
    return GestureDetector(
      onTap: _handleDismiss,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer halo glow
          Container(
            width: 86,
            height: 86,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          // Inner White Button
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.20),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.close_rounded,
                color: Color(0xFF5221A8),
                size: 30,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Tombol ✓ (Selesai): Lingkaran ungu dengan ring putih bersih dan halo glow
  Widget _buildCompleteButton() {
    return GestureDetector(
      onTap: _handleComplete,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer halo glow
          Container(
            width: 86,
            height: 86,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          // Inner Ring & Purple Button
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF5D27B5),
              border: Border.all(
                color: Colors.white,
                width: 2.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.20),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: Colors.white,
                size: 38,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Baris Snooze: tombol `-`, pill "Snooze X menit", tombol `+`
  Widget _buildSnoozeRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Minus button
          IconButton(
            onPressed: _decreaseSnooze,
            icon: const Icon(
              Icons.remove,
              color: Colors.white70,
              size: 22,
            ),
            splashRadius: 22,
          ),

          const SizedBox(width: 8),

          // Snooze Pill
          GestureDetector(
            onTap: _handleSnooze,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.22),
                  width: 1.0,
                ),
              ),
              child: Text(
                'Snooze $_snoozeMinutes menit',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  letterSpacing: 0.1,
                ),
              ),
            ),
          ),

          const SizedBox(width: 8),

          // Plus button
          IconButton(
            onPressed: _increaseSnooze,
            icon: const Icon(
              Icons.add,
              color: Colors.white70,
              size: 22,
            ),
            splashRadius: 22,
          ),
        ],
      ),
    );
  }
}
