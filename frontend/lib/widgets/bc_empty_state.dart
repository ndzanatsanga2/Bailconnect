import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'bc_button.dart';

/// État vide illustré : photo arrondie, titre, explication et action.
class BcEmptyState extends StatelessWidget {
  final String image;
  final String titre;
  final String texte;
  final String? action;
  final VoidCallback? onAction;

  const BcEmptyState({
    super.key,
    required this.image,
    required this.titre,
    required this.texte,
    this.action,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 24, 28, 110),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: Image.asset(image, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                titre,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                texte,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.sub,
                  height: 1.45,
                ),
              ),
              if (action != null) ...[
                const SizedBox(height: 20),
                BcButton(label: action!, expand: false, onPressed: onAction),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
