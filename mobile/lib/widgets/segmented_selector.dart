import 'package:flutter/material.dart';

class SegmentedOption<T> {
  final T value;
  final String label;
  final IconData? icon;
  const SegmentedOption({required this.value, required this.label, this.icon});
}

/// Sélecteur en pilule à plusieurs segments (ex : Clair/Sombre/Système),
/// utilisé dans l'écran Paramètres pour l'apparence et la langue.
class SegmentedSelector<T> extends StatelessWidget {
  final List<SegmentedOption<T>> options;
  final T valeur;
  final ValueChanged<T> onChanged;

  const SegmentedSelector({
    super.key,
    required this.options,
    required this.valeur,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outline),
        borderRadius: BorderRadius.circular(999),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          for (final option in options)
            Expanded(
              child: InkWell(
                onTap: () => onChanged(option.value),
                child: Container(
                  height: 40,
                  color: option.value == valeur
                      ? scheme.secondaryContainer
                      : Colors.transparent,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (option.icon != null) ...[
                        Icon(
                          option.icon,
                          size: 18,
                          color: option.value == valeur
                              ? scheme.onSecondaryContainer
                              : scheme.onSurface,
                        ),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        option.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: option.value == valeur
                              ? scheme.onSecondaryContainer
                              : scheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
