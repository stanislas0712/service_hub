import 'package:flutter/material.dart';

/// Indicateur de chargement centré, réutilisé sur tous les écrans à état.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}
