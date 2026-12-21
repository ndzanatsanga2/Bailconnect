import 'package:flutter/material.dart';

import '../../data/admin_repository.dart';
import '../../data/api_client.dart';
import '../../theme/app_colors.dart';
import '../../widgets/bc_badge.dart';
import '../../widgets/bc_button.dart';
import '../../widgets/bc_chip.dart';
import '../../widgets/bc_data_table.dart';
import 'admin_listing_detail_screen.dart';
import 'admin_publish_listing_screen.dart';
import '../../utils/format.dart';

const _statusFilters = [
  (null, 'Toutes'),
  ('en_attente', 'En attente'),
  ('publiee', 'Publiées'),
  ('rejetee', 'Rejetées'),
  ('louee', 'Louées'),
  ('expiree', 'Expirées'),
  ('archivee', 'Archivées'),
];

const _statusLabels = {
  'en_attente': 'En attente',
  'publiee': 'Publiée',
  'rejetee': 'Rejetée',
  'louee': 'Louée',
  'expiree': 'Expirée',
  'archivee': 'Archivée',
};

(Color, Color) _statusColors(String status) => switch (status) {
  'publiee' => (AppColors.greenLight, AppColors.greenDark),
  'en_attente' => (AppColors.amberLight, AppColors.amber),
  'rejetee' => (AppColors.dangerLight, AppColors.danger),
  _ => (AppColors.line, AppColors.sub),
};

/// Onglet Annonces — modération complète : recherche, tri, filtre par
/// statut et pagination sur l'ensemble des annonces de la plateforme.
class AdminListingsTab extends StatefulWidget {
  final String? initialStatus;

  const AdminListingsTab({super.key, this.initialStatus});

  @override
  State<AdminListingsTab> createState() => _AdminListingsTabState();
}

class _AdminListingsTabState extends State<AdminListingsTab> {
  final _repository = AdminRepository(ApiClient());
  late String? _status = widget.initialStatus;
  String? _search;
  String _ordering = '-created_at';
  int _page = 1;
  bool _loading = true;
  AdminPage<AdminListing> _result = const AdminPage(items: [], count: 0);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final result = await _repository.listingsPage(
      status: _status,
      search: _search,
      ordering: _ordering,
      page: _page,
    );
    if (!mounted) return;
    setState(() {
      _result = result;
      _loading = false;
    });
  }

  void _setStatus(String? status) {
    setState(() {
      _status = status;
      _page = 1;
    });
    _load();
  }

  void _setSearch(String value) {
    setState(() {
      _search = value.isEmpty ? null : value;
      _page = 1;
    });
    _load();
  }

  void _setOrdering(String key) {
    setState(() {
      _ordering = _ordering == key ? '-$key' : key;
      _page = 1;
    });
    _load();
  }

  Future<void> _decide(int id, bool approve) async {
    if (approve) {
      await _repository.approveListing(id);
    } else {
      await _repository.rejectListing(id);
    }
    _load();
  }

  Future<void> _archive(int id) async {
    await _repository.archiveListing(id);
    _load();
  }

  Future<void> _openDetail(int id) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AdminListingDetailScreen(listingId: id),
      ),
    );
    if (changed == true) _load();
  }

  Future<void> _delete(AdminListing listing) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer cette annonce ?'),
        content: Text(
          '« ${listing.title} » sera définitivement supprimée, avec ses '
          'photos et vidéos. Cette action est irréversible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Supprimer',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _repository.deleteListing(listing.id);
    if (mounted) _load();
  }

  Future<void> _openPublish() async {
    final published = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AdminPublishListingScreen()),
    );
    if (published == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Annonces',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: AppColors.ink,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Modération et gestion de toutes les annonces de la plateforme',
                      style: TextStyle(fontSize: 13, color: AppColors.sub),
                    ),
                  ],
                ),
              ),
              BcButton(
                label: 'Publier une annonce',
                icon: 'plus',
                expand: false,
                onPressed: _openPublish,
              ),
            ],
          ),
          const SizedBox(height: 22),
          BcDataTable<AdminListing>(
            title: 'Annonces (${_result.count})',
            loading: _loading,
            emptyLabel: 'Aucune annonce pour ce filtre.',
            searchHint: 'Titre, quartier, annonceur…',
            onSearchChanged: _setSearch,
            sortKey: _ordering.replaceFirst('-', ''),
            sortAscending: !_ordering.startsWith('-'),
            onSortChanged: _setOrdering,
            filters: [
              for (final f in _statusFilters)
                BcChip(
                  label: f.$2,
                  selected: _status == f.$1,
                  onTap: () => _setStatus(f.$1),
                ),
            ],
            columns: const [
              BcColumn('Annonce', flex: 3, sortKey: 'title'),
              BcColumn('Annonceur', flex: 2),
              BcColumn('Quartier', flex: 2),
              BcColumn('Loyer', flex: 2, sortKey: 'rent_amount'),
              BcColumn('Statut', flex: 2),
              BcColumn('Actions', flex: 3),
            ],
            rows: _result.items,
            page: _page,
            pageCount: (_result.count / 10).ceil().clamp(1, 999999),
            totalCount: _result.count,
            onPageChanged: (page) {
              setState(() => _page = page);
              _load();
            },
            cellsBuilder: (listing) {
              final (bg, fg) = _statusColors(listing.status);
              return [
                InkWell(
                  onTap: () => _openDetail(listing.id),
                  child: Text(
                    listing.title,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.greenDark,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline,
                      decorationColor: AppColors.line,
                    ),
                  ),
                ),
                Text(listing.ownerDisplay, overflow: TextOverflow.ellipsis),
                Text(listing.neighborhood, overflow: TextOverflow.ellipsis),
                Text(fcfaCourt(listing.rentAmount)),
                BcPill(
                  label: _statusLabels[listing.status] ?? listing.status,
                  background: bg,
                  foreground: fg,
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (listing.status == 'en_attente') ...[
                      BcButton(
                        label: 'Valider',
                        icon: 'check',
                        expand: false,
                        onPressed: () => _decide(listing.id, true),
                      ),
                      BcButton(
                        label: 'Rejeter',
                        icon: 'close',
                        expand: false,
                        variant: BcButtonVariant.ghost,
                        onPressed: () => _decide(listing.id, false),
                      ),
                    ],
                    if (listing.status != 'archivee')
                      BcButton(
                        label: 'Archiver',
                        icon: 'bookmark',
                        expand: false,
                        variant: BcButtonVariant.ghost,
                        onPressed: () => _archive(listing.id),
                      ),
                    BcButton(
                      label: 'Supprimer',
                      icon: 'close',
                      expand: false,
                      variant: BcButtonVariant.ghost,
                      onPressed: () => _delete(listing),
                    ),
                  ],
                ),
              ];
            },
          ),
        ],
      ),
    );
  }
}
