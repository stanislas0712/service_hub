import 'package:flutter/material.dart';

import 'empty_view.dart';
import 'error_view.dart';
import 'loading_view.dart';

/// Enveloppe un RefreshIndicator (pull-to-refresh) autour d'un contenu à
/// état : chargement, erreur, vide ou liste garnie.
///
/// Le pull-to-refresh nécessite un enfant scrollable : quand le contenu
/// n'en est pas un (spinner, message d'erreur, message vide), on le force
/// dans un ListView pour que le geste reste toujours disponible, même
/// hors de l'état "liste garnie".
class RefreshableState extends StatelessWidget {
  final bool enChargement;
  final String? erreur;
  final bool estVide;
  final String messageVide;
  final IconData iconeVide;
  final Future<void> Function() onRefresh;
  final VoidCallback onRetry;
  final Widget Function() constructeurListe;

  const RefreshableState({
    super.key,
    required this.enChargement,
    required this.erreur,
    required this.estVide,
    required this.messageVide,
    required this.onRefresh,
    required this.onRetry,
    required this.constructeurListe,
    this.iconeVide = Icons.inbox_outlined,
  });

  @override
  Widget build(BuildContext context) {
    if (!enChargement && erreur == null && !estVide) {
      return RefreshIndicator(onRefresh: onRefresh, child: constructeurListe());
    }

    final Widget contenu;
    if (enChargement) {
      contenu = const LoadingView();
    } else if (erreur != null) {
      contenu = ErrorView(message: erreur!, onRetry: onRetry);
    } else {
      contenu = EmptyView(message: messageVide, icon: iconeVide);
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [SizedBox(height: constraints.maxHeight, child: contenu)],
        ),
      ),
    );
  }
}
