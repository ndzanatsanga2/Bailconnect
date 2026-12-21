import 'package:flutter/material.dart';

import '../../data/api_client.dart';
import '../../data/auth_repository.dart';
import '../../data/favorite_repository.dart';
import '../../data/token_store.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_gradients.dart';
import '../../widgets/bc_empty_state.dart';
import '../../widgets/bc_icon.dart';
import '../auth/auth_helpers.dart';
import 'listing_detail_screen.dart';
import '../../utils/format.dart';

/// Liste des biens favoris du locataire connecté.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final _authRepository = AuthRepository(ApiClient());
  final _favoriteRepository = FavoriteRepository(ApiClient());
  bool _checkingAuth = true;
  bool _authenticated = false;
  late Future<List<FavoriteItem>> _favoritesFuture;

  @override
  void initState() {
    super.initState();
    TokenStore.sessionChanges.addListener(_checkAuth);
    _checkAuth();
  }

  @override
  void dispose() {
    TokenStore.sessionChanges.removeListener(_checkAuth);
    super.dispose();
  }

  Future<void> _checkAuth() async {
    final authenticated = await _authRepository.isAuthenticated;
    if (!mounted) return;
    setState(() {
      _authenticated = authenticated;
      _checkingAuth = false;
      if (authenticated) _favoritesFuture = _favoriteRepository.list();
    });
  }

  Future<void> _login() async {
    if (await ensureAuthenticated(context)) {
      setState(() {
        _authenticated = true;
        _favoritesFuture = _favoriteRepository.list();
      });
    }
  }

  Future<void> _remove(FavoriteItem favorite) async {
    await _favoriteRepository.remove(favorite.id);
    if (!mounted) return;
    setState(() => _favoritesFuture = _favoriteRepository.list());
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingAuth) return const Center(child: CircularProgressIndicator());

    if (!_authenticated) {
      return BcEmptyState(
        image: 'assets/images/chambre.jpg',
        titre: 'Gardez vos coups de cœur',
        texte:
            'Connectez-vous pour enregistrer les logements qui vous plaisent et les retrouver ici.',
        action: 'Se connecter',
        onAction: _login,
      );
    }

    return FutureBuilder<List<FavoriteItem>>(
      future: _favoritesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Erreur : ${snapshot.error}',
              style: const TextStyle(color: AppColors.sub),
            ),
          );
        }
        final favorites = snapshot.data ?? [];
        if (favorites.isEmpty) {
          return const Center(
            child: Text(
              'Aucun favori pour l\'instant.',
              style: TextStyle(color: AppColors.sub),
            ),
          );
        }
        return SafeArea(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: favorites.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final favorite = favorites[index];
              return InkWell(
                borderRadius: BorderRadius.circular(15),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        ListingDetailScreen(listingId: favorite.listing.id),
                  ),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.paper,
                    border: Border.all(color: AppColors.line),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    children: [
                      // Vignette : première photo du bien, dégradé à défaut.
                      Container(
                        width: 84,
                        height: 74,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          gradient:
                              AppGradients.all[favorite.listing.id %
                                  AppGradients.all.length],
                          borderRadius: const BorderRadius.horizontal(
                            left: Radius.circular(15),
                          ),
                        ),
                        child: () {
                          final photo = favorite.listing.media
                              .where((m) => m.mediaType == 'photo')
                              .map((m) => m.file)
                              .firstOrNull;
                          return photo == null
                              ? null
                              : Image.network(
                                  photo,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) =>
                                      const SizedBox.shrink(),
                                );
                        }(),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                favorite.listing.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                favorite.listing.neighborhood,
                                style: const TextStyle(
                                  color: AppColors.sub,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                fcfa(favorite.listing.rentAmount),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                  color: AppColors.greenDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => _remove(favorite),
                        customBorder: const CircleBorder(),
                        child: const Padding(
                          padding: EdgeInsets.all(14),
                          child: BcIcon(
                            'heart',
                            size: 18,
                            color: AppColors.amber,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
