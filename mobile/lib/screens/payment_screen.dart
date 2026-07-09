import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/locale_provider.dart';
import '../services/api_exception.dart';
import '../services/demandes_api.dart';

class _Operateur {
  final String nom;
  final Color couleur;
  final String initiales;
  const _Operateur({
    required this.nom,
    required this.couleur,
    required this.initiales,
  });
}

const _operateurs = [
  _Operateur(nom: 'Orange Money', couleur: Color(0xFFFF7900), initiales: 'OM'),
  _Operateur(nom: 'Moov Money', couleur: Color(0xFF0072CE), initiales: 'MM'),
  _Operateur(nom: 'Telecel Money', couleur: Color(0xFFE30613), initiales: 'TM'),
  _Operateur(nom: 'Wave', couleur: Color(0xFF1DC2E8), initiales: 'W'),
];

/// Simulation d'un paiement mobile money : choix de l'opérateur (Orange
/// Money, Moov Money, Telecel Money, Wave), montant affiché (fixé par le
/// prix du service), puis validation. Aucune intégration de paiement
/// réelle : c'est une simulation, comme demandé par le test.
class PaymentScreen extends StatefulWidget {
  final int demandeId;
  final String serviceNom;
  final String? montant;

  const PaymentScreen({
    super.key,
    required this.demandeId,
    required this.serviceNom,
    this.montant,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String? _operateurChoisi;
  bool _envoiEnCours = false;
  String? _erreur;

  Future<void> _valider() async {
    final s = context.read<LocaleProvider>().s;
    if (_operateurChoisi == null) {
      setState(() => _erreur = s.selectOperatorRequired);
      return;
    }

    setState(() {
      _envoiEnCours = true;
      _erreur = null;
    });
    try {
      await context.read<DemandesApi>().payer(widget.demandeId);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _envoiEnCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(s.paymentTitle)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.serviceNom,
                          style: TextStyle(
                            fontSize: 15,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.amountToPay,
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                        Text(
                          '${widget.montant ?? '—'} FCFA',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    s.selectPaymentMethod,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 10),
                  RadioGroup<String>(
                    groupValue: _operateurChoisi,
                    onChanged: (v) => setState(() {
                      _operateurChoisi = v;
                      _erreur = null;
                    }),
                    child: Column(
                      children: [
                        for (final operateur in _operateurs)
                          Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: RadioListTile<String>(
                              value: operateur.nom,
                              secondary: CircleAvatar(
                                backgroundColor: operateur.couleur,
                                child: Text(
                                  operateur.initiales,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              title: Text(operateur.nom),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (_erreur != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _erreur!,
                      style: TextStyle(color: scheme.error),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: scheme.outlineVariant)),
              ),
              child: FilledButton(
                onPressed: _envoiEnCours ? null : _valider,
                child: _envoiEnCours
                    ? SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: scheme.onPrimary,
                        ),
                      )
                    : Text(s.validatePayment),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
