import 'package:flutter/material.dart';

import '../models/demande.dart';

/// Thème Material 3 de l'application, avec des jetons de couleur précis
/// (extraits de la maquette de design fournie, seed "bleu") pour un rendu
/// fidèle en mode clair et sombre.
class AppTheme {
  AppTheme._();

  static ThemeData light() => _construire(_lightScheme);
  static ThemeData dark() => _construire(_darkScheme);

  static const _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF1E5AA8),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFD6E3FF),
    onPrimaryContainer: Color(0xFF001B3E),
    secondary: Color(0xFF535F70),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFD7E3F8),
    onSecondaryContainer: Color(0xFF101C2B),
    tertiary: Color(0xFF6B5778),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFF3DAFF),
    onTertiaryContainer: Color(0xFF251432),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF410002),
    surface: Color(0xFFFAF9FD),
    onSurface: Color(0xFF1A1C1E),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF4F3F7),
    surfaceContainer: Color(0xFFEEEDF1),
    surfaceContainerHigh: Color(0xFFE8E7EC),
    surfaceContainerHighest: Color(0xFFE3E2E6),
    onSurfaceVariant: Color(0xFF42474E),
    outline: Color(0xFF73777F),
    outlineVariant: Color(0xFFC3C6CF),
    inverseSurface: Color(0xFF2F3033),
    onInverseSurface: Color(0xFFF1F0F4),
    inversePrimary: Color(0xFFA7C8FF),
    scrim: Color(0x66000000),
  );

  static const _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFA7C8FF),
    onPrimary: Color(0xFF00315D),
    primaryContainer: Color(0xFF004884),
    onPrimaryContainer: Color(0xFFD6E3FF),
    secondary: Color(0xFFBBC7DB),
    onSecondary: Color(0xFF253141),
    secondaryContainer: Color(0xFF3B4858),
    onSecondaryContainer: Color(0xFFD7E3F8),
    tertiary: Color(0xFFD7BEE4),
    onTertiary: Color(0xFF3B2948),
    tertiaryContainer: Color(0xFF523F5F),
    onTertiaryContainer: Color(0xFFF3DAFF),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF111318),
    onSurface: Color(0xFFE3E2E6),
    surfaceContainerLowest: Color(0xFF0C0E13),
    surfaceContainerLow: Color(0xFF191C20),
    surfaceContainer: Color(0xFF1D2024),
    surfaceContainerHigh: Color(0xFF282A2F),
    surfaceContainerHighest: Color(0xFF33353A),
    onSurfaceVariant: Color(0xFFC3C6CF),
    outline: Color(0xFF8D9199),
    outlineVariant: Color(0xFF42474E),
    inverseSurface: Color(0xFFE3E2E6),
    onInverseSurface: Color(0xFF2F3033),
    inversePrimary: Color(0xFF1E5AA8),
    scrim: Color(0x99000000),
  );

  static ThemeData _construire(ColorScheme scheme) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      inputDecorationTheme: InputDecorationTheme(
        border: const OutlineInputBorder(),
        floatingLabelStyle: TextStyle(color: scheme.primary),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainer,
        indicatorColor: scheme.secondaryContainer,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }
}

/// Jeu de couleurs (fond, texte, pastille) pour les badges de statut d'une
/// demande, avec des valeurs distinctes en clair et en sombre — reprises
/// telles quelles de la maquette de design.
class StatusColors {
  final Color fond;
  final Color texte;
  final Color pastille;
  const StatusColors({
    required this.fond,
    required this.texte,
    required this.pastille,
  });

  static StatusColors of(DemandeStatut statut, Brightness brightness) {
    final sombre = brightness == Brightness.dark;
    switch (statut) {
      case DemandeStatut.nouvelle:
        return sombre
            ? const StatusColors(
                fond: Color(0xFF004884),
                texte: Color(0xFFD6E3FF),
                pastille: Color(0xFFA7C8FF),
              )
            : const StatusColors(
                fond: Color(0xFFD6E3FF),
                texte: Color(0xFF001B3E),
                pastille: Color(0xFF1E5AA8),
              );
      case DemandeStatut.enCours:
        return sombre
            ? const StatusColors(
                fond: Color(0xFF5E4200),
                texte: Color(0xFFFFDDB0),
                pastille: Color(0xFFFFB871),
              )
            : const StatusColors(
                fond: Color(0xFFFFDDB0),
                texte: Color(0xFF3B2900),
                pastille: Color(0xFFB26A00),
              );
      case DemandeStatut.terminee:
        return sombre
            ? const StatusColors(
                fond: Color(0xFF005229),
                texte: Color(0xFFB6F2C4),
                pastille: Color(0xFF7CD79A),
              )
            : const StatusColors(
                fond: Color(0xFFB6F2C4),
                texte: Color(0xFF00210F),
                pastille: Color(0xFF1E7A46),
              );
      case DemandeStatut.annulee:
        return sombre
            ? const StatusColors(
                fond: Color(0xFF3B4858),
                texte: Color(0xFFC3C6CF),
                pastille: Color(0xFF8D9199),
              )
            : const StatusColors(
                fond: Color(0xFFE2E2E9),
                texte: Color(0xFF44474C),
                pastille: Color(0xFF73777F),
              );
    }
  }
}
