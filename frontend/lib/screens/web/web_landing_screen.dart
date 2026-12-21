import 'package:flutter/material.dart';

import '../../data/api_client.dart';
import '../../data/auth_repository.dart';
import '../../data/feed_repository.dart';
import '../../utils/format.dart';
import '../../theme/app_colors.dart';
import '../../theme/breakpoints.dart';
import '../../widgets/bc_button.dart';
import '../../widgets/bc_icon.dart';
import '../../widgets/bc_logo.dart';
import '../auth/post_login_routing.dart';
import 'web_login_screen.dart';

const _features = [
  (
    'grid',
    'Publiez vos annonces',
    'Ajoutez photos et vidéos de vos biens en quelques minutes.',
  ),
  (
    'inbox',
    'Recevez les demandes',
    'Les locataires intéressés vous contactent directement.',
  ),
  (
    'chart',
    'Suivez vos biens',
    'Statut, fraîcheur et statistiques de vos annonces au même endroit.',
  ),
];

/// Point d'entrée web de Bailconnect — landing du back-office (jamais l'app
/// client, mobile uniquement). Vérifie d'abord une session existante :
/// un admin ou un bailleur déjà connecté est routé directement vers son
/// espace ([routeAfterAuth]) sans repasser par cette page.
class WebLandingScreen extends StatefulWidget {
  const WebLandingScreen({super.key});

  @override
  State<WebLandingScreen> createState() => _WebLandingScreenState();
}

const kClientMobileOnlyMessage =
    "L'espace locataire se trouve sur l'application mobile Bailconnect — recherchez et contactez des annonceurs depuis votre téléphone.";

class _WebLandingScreenState extends State<WebLandingScreen> {
  final _authRepository = AuthRepository(ApiClient());
  bool _showClientNotice = false;
  late final Future<List<PublicListing>> _apercu = FeedRepository(ApiClient())
      .fetch()
      .then((l) => l.take(3).toList())
      .catchError((_) => <PublicListing>[]);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoRoute());
  }

  Future<void> _autoRoute() async {
    final user = await _authRepository.me();
    if (!mounted) return;
    await routeAfterAuth(
      context,
      user,
      authRepository: _authRepository,
      isMobileBuild: isMobileLayout(context),
    );
  }

  void _openLogin() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const WebLoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _bande(color: AppColors.paper, child: _topBar(), vertical: 14),
              _bande(
                color: AppColors.paper,
                child: _hero(context),
                vertical: 48,
              ),
              _bande(child: _annoncesRecentes(context), vertical: 56),
              _bande(
                color: AppColors.paper,
                child: _roleChoice(context),
                vertical: 56,
              ),
              _bande(child: _featureGrid(context), vertical: 56),
              _footer(),
            ],
          ),
        ),
      ),
    );
  }

  /// Bande pleine largeur, contenu centré et limité à 1160 px.
  Widget _bande({required Widget child, Color? color, double vertical = 40}) {
    return Container(
      color: color,
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: vertical),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1160),
          child: child,
        ),
      ),
    );
  }

  Widget _titreSection(String surtitre, String titre, {String? sousTitre}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          surtitre,
          style: const TextStyle(
            color: AppColors.amber,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          titre,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
            height: 1.15,
            letterSpacing: -0.4,
          ),
        ),
        if (sousTitre != null) ...[
          const SizedBox(height: 8),
          Text(
            sousTitre,
            style: const TextStyle(
              fontSize: 14.5,
              color: AppColors.sub,
              height: 1.5,
            ),
          ),
        ],
      ],
    );
  }

  Widget _topBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const BcLogoLockup(),
        BcButton(label: 'Se connecter', expand: false, onPressed: _openLogin),
      ],
    );
  }

  Widget _hero(BuildContext context) {
    final narrow = MediaQuery.of(context).size.width < 900;
    final texte = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.amberLight,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            'Espace bailleurs & équipe Bailconnect',
            style: TextStyle(
              color: AppColors.amber,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Louez votre bien à Yaoundé\nsans courir après les locataires',
          style: TextStyle(
            fontSize: narrow ? 30 : 44,
            fontWeight: FontWeight.w800,
            height: 1.1,
            letterSpacing: -0.8,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          "Publiez vos biens en quelques minutes, recevez les demandes de "
          "locataires vérifiés et suivez vos annonces depuis votre navigateur. "
          "Les locataires cherchent leur logement sur l'application mobile Bailconnect.",
          style: TextStyle(fontSize: 15.5, color: AppColors.sub, height: 1.55),
        ),
        const SizedBox(height: 28),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            BcButton(
              label: 'Se connecter',
              icon: 'chevron',
              expand: false,
              onPressed: _openLogin,
            ),
            BcButton(
              label: 'Publier un bien',
              icon: 'plus',
              variant: BcButtonVariant.ghost,
              expand: false,
              onPressed: _openLogin,
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Wrap(
          spacing: 20,
          runSpacing: 8,
          children: [
            _Point('Annonces vérifiées par l\'équipe'),
            _Point('Demandes centralisées'),
            _Point('Gratuit pour publier'),
          ],
        ),
      ],
    );
    final visuel = AspectRatio(
      aspectRatio: 1.15,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Image.asset('assets/images/villa.jpg', fit: BoxFit.cover),
            ),
          ),
          const Positioned(
            left: -18,
            bottom: 28,
            child: _CarteFlottante(
              icone: 'inbox',
              titre: 'Nouvelle demande',
              texte: 'Villa 4 chambres · Bastos',
            ),
          ),
          const Positioned(
            right: -14,
            top: 26,
            child: _CarteFlottante(
              icone: 'check',
              titre: 'Annonce validée',
              texte: 'Visible par les locataires',
              couleur: AppColors.green,
            ),
          ),
        ],
      ),
    );
    if (narrow) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [texte, const SizedBox(height: 36), visuel],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(flex: 11, child: texte),
        const SizedBox(width: 56),
        Expanded(flex: 10, child: visuel),
      ],
    );
  }

  Widget _annoncesRecentes(BuildContext context) {
    final narrow = MediaQuery.of(context).size.width < 900;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _titreSection(
          'En ce moment sur Bailconnect',
          'Des logements publiés par des bailleurs comme vous',
          sousTitre:
              'Les dernières annonces validées, telles que les locataires les voient.',
        ),
        const SizedBox(height: 24),
        FutureBuilder<List<PublicListing>>(
          future: _apercu,
          builder: (context, snapshot) {
            final annonces = snapshot.data ?? const <PublicListing>[];
            if (snapshot.connectionState != ConnectionState.done) {
              // Cartes fantômes statiques (pas d'animation) pendant le chargement.
              return Row(
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(width: 18),
                    Expanded(
                      child: Container(
                        height: 280,
                        decoration: BoxDecoration(
                          color: AppColors.line,
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                  ],
                ],
              );
            }
            if (annonces.isEmpty) {
              return const _EncartVide();
            }
            final cartes = [
              for (final a in annonces) _CarteAnnonce(annonce: a),
            ];
            if (narrow) {
              return Column(
                children: [
                  for (final c in cartes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: c,
                    ),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < cartes.length; i++) ...[
                  Expanded(child: cartes[i]),
                  if (i != cartes.length - 1) const SizedBox(width: 18),
                ],
                for (var i = cartes.length; i < 3; i++) ...[
                  const SizedBox(width: 18),
                  const Expanded(child: SizedBox()),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _footer() {
    return Container(
      color: AppColors.greenDark,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1160),
          child: const Wrap(
            alignment: WrapAlignment.spaceBetween,
            runSpacing: 10,
            spacing: 24,
            children: [
              Text(
                'Bailconnect · Yaoundé, Cameroun',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Conçu et développé par Ndzana Tobie Kevin',
                style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 12.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _selectRole(String role) {
    if (role == 'client') {
      setState(() => _showClientNotice = true);
      return;
    }
    setState(() => _showClientNotice = false);
    _openLogin();
  }

  Widget _roleChoice(BuildContext context) {
    final narrow = MediaQuery.of(context).size.width < 760;
    // Aligné à gauche comme les autres sections.
    const roles = [
      (
        'client',
        'home',
        'Locataire',
        'Cherchez un logement et échangez avec des annonceurs.',
      ),
      (
        'bailleur',
        'grid',
        'Bailleur',
        'Publiez vos biens et suivez vos demandes.',
      ),
      (
        'admin',
        'settings',
        'Administrateur',
        'Modérez les annonces et gérez la plateforme.',
      ),
    ];
    final cards = [for (final r in roles) _roleCard(r)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _titreSection('Votre espace', 'Vous êtes…'),
        const SizedBox(height: 20),
        narrow
            ? Column(
                children: [
                  for (final card in cards) ...[
                    card,
                    const SizedBox(height: 12),
                  ],
                ],
              )
            : IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < cards.length; i++) ...[
                      Expanded(child: cards[i]),
                      if (i != cards.length - 1) const SizedBox(width: 16),
                    ],
                  ],
                ),
              ),
        if (_showClientNotice) ...[
          const SizedBox(height: 16),
          _clientNoticePanel(),
        ],
      ],
    );
  }

  Widget _roleCard((String, String, String, String) role) {
    final (id, icon, title, description) = role;
    final active = id == 'client' && _showClientNotice;
    return InkWell(
      onTap: () => _selectRole(id),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.paper,
          border: Border.all(
            color: active ? AppColors.amber : AppColors.line,
            width: active ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppColors.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.greenLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: BcIcon(icon, size: 18, color: AppColors.greenDark),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.sub,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _clientNoticePanel() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.amberLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const BcIcon('phone', size: 18, color: AppColors.amber),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              kClientMobileOnlyMessage,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.ink,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _featureGrid(BuildContext context) {
    final narrow = MediaQuery.of(context).size.width < 900;
    final liste = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _titreSection(
          'Comment ça marche',
          'Tout votre parc locatif au même endroit',
        ),
        const SizedBox(height: 22),
        for (final f in _features) ...[
          _featureCard(f),
          const SizedBox(height: 14),
        ],
      ],
    );
    final image = ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: AspectRatio(
        aspectRatio: 0.95,
        child: Image.asset('assets/images/quartier.jpg', fit: BoxFit.cover),
      ),
    );
    if (narrow) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [liste, const SizedBox(height: 24), image],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: image),
        const SizedBox(width: 56),
        Expanded(child: liste),
      ],
    );
  }

  Widget _featureCard((String, String, String) feature) {
    final (icon, title, description) = feature;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.paper,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.greenLight,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Center(
              child: BcIcon(icon, size: 19, color: AppColors.greenDark),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.sub,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Point extends StatelessWidget {
  final String texte;
  const _Point(this.texte);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const BcIcon('check', size: 15, color: AppColors.green),
        const SizedBox(width: 6),
        Text(
          texte,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _CarteFlottante extends StatelessWidget {
  final String icone;
  final String titre;
  final String texte;
  final Color couleur;
  const _CarteFlottante({
    required this.icone,
    required this.titre,
    required this.texte,
    this.couleur = AppColors.amber,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppColors.cardShadowHover,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: couleur.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(child: BcIcon(icone, size: 16, color: couleur)),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titre,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              Text(
                texte,
                style: const TextStyle(fontSize: 11.5, color: AppColors.sub),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CarteAnnonce extends StatelessWidget {
  final PublicListing annonce;
  const _CarteAnnonce({required this.annonce});

  @override
  Widget build(BuildContext context) {
    final photo = annonce.media
        .where((m) => m.mediaType == 'photo')
        .map((m) => m.file)
        .firstOrNull;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppColors.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 4 / 3,
            child: Stack(
              fit: StackFit.expand,
              children: [
                photo == null
                    ? const ColoredBox(color: AppColors.greenLight)
                    : Image.network(
                        photo,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const ColoredBox(color: AppColors.greenLight),
                      ),
                if (annonce.verified)
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.paper,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          BcIcon('check', size: 12, color: AppColors.green),
                          SizedBox(width: 4),
                          Text(
                            'Vérifié',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.greenDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  annonce.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const BcIcon('pin', size: 13, color: AppColors.sub),
                    const SizedBox(width: 4),
                    Text(
                      annonce.neighborhood,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.sub,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: fcfa(annonce.rentAmount),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.greenDark,
                          fontSize: 16,
                        ),
                      ),
                      const TextSpan(
                        text: ' / mois',
                        style: TextStyle(color: AppColors.sub, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EncartVide extends StatelessWidget {
  const _EncartVide();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppColors.cardShadow,
      ),
      child: const Text(
        'Les premières annonces arrivent bientôt. Publiez la vôtre pour apparaître ici.',
        style: TextStyle(color: AppColors.sub, fontSize: 14),
      ),
    );
  }
}
