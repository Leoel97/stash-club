import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../app/theme.dart';
import 'widgets/glass.dart';

/// Schermata temporanea per le sezioni non ancora sviluppate (Mappa, Profilo).
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.icon, required this.title, required this.text, this.actionLabel, this.onAction});
  final IconData icon;
  final String title;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).lang.s;
    return Stack(
      children: [
        Positioned(
          right: -120,
          top: -110,
          child: Container(
            width: 300,
            height: 300,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: SC.bordeaux.withValues(alpha: .45), blurRadius: 120, spreadRadius: 40)],
            ),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Glass(
              radius: 28,
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 36, color: SC.gold),
                  const SizedBox(height: 12),
                  Text(s.comingSoon.toUpperCase(), style: T.eyebrow()),
                  const SizedBox(height: 6),
                  Text(title, style: T.display(28)),
                  const SizedBox(height: 10),
                  Text(text, textAlign: TextAlign.center, style: T.ui(14, color: SC.muted, height: 1.4)),
                  if (actionLabel != null) ...[
                    const SizedBox(height: 18),
                    GestureDetector(
                      onTap: onAction,
                      child: Container(
                        height: 46,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: SC.bordeauxGradient,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: SC.gold.withValues(alpha: .5)),
                        ),
                        child: Text(actionLabel!, style: T.ui(14, weight: 700)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
