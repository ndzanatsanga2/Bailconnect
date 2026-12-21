import 'package:flutter/material.dart';

import '../../data/api_client.dart';
import '../../data/auth_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/breakpoints.dart';
import '../../widgets/bc_button.dart';
import '../../widgets/bc_icon.dart';
import '../../widgets/bc_logo.dart';
import '../../widgets/bc_password_field.dart';
import '../auth/post_login_routing.dart';

/// Connexion web dédiée — page pleine écran (jamais le dialog centré de
/// [openAuthFlow], jamais de cadre téléphone), partagée par les deux rôles
/// admissibles sur le web : administrateur et bailleur. Le routage après
/// connexion (back-office, espace bailleur, ou refus pour un compte client
/// pur) est entièrement délégué à [routeAfterAuth].
class WebLoginScreen extends StatefulWidget {
  const WebLoginScreen({super.key});

  @override
  State<WebLoginScreen> createState() => _WebLoginScreenState();
}

class _WebLoginScreenState extends State<WebLoginScreen> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authRepository = AuthRepository(ApiClient());
  bool _loading = false;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final identifier = _identifierController.text.trim();
    final password = _passwordController.text;
    if (identifier.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Renseignez votre identifiant et votre mot de passe.'),
        ),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      final user = await _authRepository.login(
        identifier,
        password,
        rememberMe: true,
      );
      if (!mounted) return;
      await routeAfterAuth(
        context,
        user,
        authRepository: _authRepository,
        isMobileBuild: isMobileLayout(context),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final large = MediaQuery.of(context).size.width >= 900;
    final formulaire = Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: BcLogoMark(size: 52),
              ),
              const SizedBox(height: 22),
              const Text(
                'Connexion',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Accédez à votre espace bailleur ou au back-office administrateur.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.sub,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 28),
              TextField(
                controller: _identifierController,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.username],
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Email ou numéro de téléphone',
                  filled: true,
                  fillColor: AppColors.bg,
                  prefixIcon: const Padding(
                    padding: EdgeInsets.all(13),
                    child: BcIcon('user', size: 16, color: AppColors.sub),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              BcPasswordField(
                controller: _passwordController,
                label: 'Mot de passe',
                onSubmitted: (_) => _loading ? null : _submit(),
              ),
              const SizedBox(height: 22),
              BcButton(
                label: _loading ? 'Connexion…' : 'Se connecter',
                onPressed: _loading ? null : _submit,
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.amberLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Démo : bailleur.demo@bailconnect.cm · mot de passe Bailconnect2026',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.ink,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Scaffold(
      backgroundColor: AppColors.paper,
      body: SafeArea(
        child: Stack(
          children: [
            Row(
              children: [
                if (large)
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          'assets/images/duplex.jpg',
                          fit: BoxFit.cover,
                        ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x14065C39), Color(0xE6065C39)],
                            ),
                          ),
                        ),
                        const Positioned(
                          left: 40,
                          right: 40,
                          bottom: 44,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Vos biens, vos demandes,\nvos locataires.',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 30,
                                  fontWeight: FontWeight.w800,
                                  height: 1.15,
                                ),
                              ),
                              SizedBox(height: 10),
                              Text(
                                'Tout votre parc locatif à Yaoundé, suivi depuis un seul écran.',
                                style: TextStyle(
                                  color: Color(0xE6FFFFFF),
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                Expanded(child: formulaire),
              ],
            ),
            Positioned(
              top: 12,
              left: 12,
              child: Material(
                color: large ? Colors.white : Colors.transparent,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.of(context).maybePop(),
                  child: const Padding(
                    padding: EdgeInsets.all(10),
                    child: BcIcon('back', size: 19, color: AppColors.ink),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
