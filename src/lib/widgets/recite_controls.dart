import 'package:flutter/material.dart';

import '../services/recite_reveal.dart';

/// Hifz-mode control bar for the Mushaf page: mic (recite to reveal), Hint
/// (reveal next word), Peek (hold to show the page), and Reset.
class ReciteControls extends StatelessWidget {
  final ReciteRevealController controller;
  final VoidCallback onReset;
  const ReciteControls(
      {super.key, required this.controller, required this.onReset});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final listening = controller.isListening;
    final progress =
        controller.total == 0 ? 0.0 : controller.revealedCount / controller.total;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
                value: progress, minHeight: 3, backgroundColor: cs.surfaceContainerHighest),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Hint — reveal the next word.
              _RoundBtn(
                icon: Icons.lightbulb_outline,
                label: 'Hint',
                onTap: controller.hint,
                cs: cs,
              ),
              // Mic — recite to reveal.
              GestureDetector(
                onTap: controller.toggleListen,
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: listening ? cs.error : cs.primary,
                    boxShadow: [
                      BoxShadow(
                        color: (listening ? cs.error : cs.primary)
                            .withValues(alpha: 0.4),
                        blurRadius: listening ? 16 : 6,
                        spreadRadius: listening ? 2 : 0,
                      ),
                    ],
                  ),
                  child: Icon(listening ? Icons.stop : Icons.mic,
                      color: cs.onPrimary, size: 28),
                ),
              ),
              // Peek — hold to reveal the whole page.
              GestureDetector(
                onTapDown: (_) => controller.peek(true),
                onTapUp: (_) => controller.peek(false),
                onTapCancel: () => controller.peek(false),
                child: _RoundBtn(
                  icon: Icons.visibility,
                  label: 'Peek',
                  onTap: null,
                  cs: cs,
                  active: controller.peeking,
                ),
              ),
              // Reset — hide everything again.
              _RoundBtn(
                icon: Icons.restart_alt,
                label: 'Reset',
                onTap: onReset,
                cs: cs,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoundBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final ColorScheme cs;
  final bool active;
  const _RoundBtn(
      {required this.icon,
      required this.label,
      required this.onTap,
      required this.cs,
      this.active = false});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 22, color: active ? cs.primary : cs.onSurfaceVariant),
            Text(label,
                style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}
