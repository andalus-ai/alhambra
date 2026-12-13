import 'dart:async';
import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

/// 2.11 Communication — Voice call (masked number)
/// A simulated in-app calling UI (no real telephony backend). Shows the
/// masked number, a call timer, and standard call controls.
class CallScreen extends StatefulWidget {
  final String calleeName;
  final String maskedNumber;
  /// When opened from a screen with a matching `Hero(tag: heroTag, ...)`
  /// (e.g. `DriverInfoCard`'s avatar), the avatar animates smoothly into
  /// this screen instead of just appearing.
  final String? heroTag;

  const CallScreen({super.key, required this.calleeName, this.maskedNumber = '+62 8xx-xxxx-2201', this.heroTag});

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  Timer? _timer;
  int _seconds = 0;
  bool _muted = false;
  bool _speaker = false;
  bool _connected = false;

  @override
  void initState() {
    super.initState();
    // Simulate call connecting, then start the timer.
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      setState(() => _connected = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _seconds++);
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _durationLabel {
    final m = (_seconds ~/ 60).toString().padLeft(2, '0');
    final s = (_seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14131F),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          child: Column(
            children: [
              const SizedBox(height: 30),
              Hero(
                tag: widget.heroTag ?? 'call-avatar-${widget.calleeName}',
                child: CircleAvatar(
                  radius: 52,
                  backgroundColor: AppColors.primary,
                  child: Text(
                    widget.calleeName.isNotEmpty ? widget.calleeName[0].toUpperCase() : '?',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 36),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(widget.calleeName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20)),
              const SizedBox(height: 6),
              Text('Masked number · ${widget.maskedNumber}', style: const TextStyle(color: Colors.white54, fontSize: 12.5)),
              const SizedBox(height: 10),
              Text(
                _connected ? _durationLabel : 'Connecting…',
                style: const TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _CallControlButton(
                    icon: _muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                    label: 'Mute',
                    active: _muted,
                    onTap: () => setState(() => _muted = !_muted),
                  ),
                  _CallControlButton(
                    icon: Icons.dialpad_rounded,
                    label: 'Keypad',
                    onTap: () {},
                  ),
                  _CallControlButton(
                    icon: _speaker ? Icons.volume_up_rounded : Icons.volume_down_rounded,
                    label: 'Speaker',
                    active: _speaker,
                    onTap: () => setState(() => _speaker = !_speaker),
                  ),
                ],
              ),
              const SizedBox(height: 36),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: const BoxDecoration(color: AppColors.danger, shape: BoxShape.circle),
                  child: const Icon(Icons.call_end_rounded, color: Colors.white, size: 30),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _CallControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _CallControlButton({required this.icon, required this.label, required this.onTap, this.active = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          color: active ? Colors.white : Colors.white12,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Icon(icon, color: active ? const Color(0xFF14131F) : Colors.white, size: 22),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
