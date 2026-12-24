import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/command_menu.dart';
import '../widgets/skeleton.dart';
import '../widgets/ui.dart';

/// Search freelancers by name, bio or category from one search bar.
class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.state,
    required this.onOpenProfile,
    required this.onOpenCommandMenu,
  });

  final AppState state;
  final ValueChanged<Profile> onOpenProfile;
  final VoidCallback onOpenCommandMenu;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _query = TextEditingController();
  Timer? _debounce;
  List<Profile> _results = [];
  String? _selectedCategory;
  bool _initialLoading = true;
  bool _hasLoadedOnce = false;
  bool _validating = false;
  String? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _search();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _onQueryChanged(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _search);
  }

  void _pickCategory(String? category) {
    setState(() => _selectedCategory = category);
    _search();
  }

  /// Stale-while-validate: old matches stay on screen while the new search
  /// runs. The thin bar above the list shows that a check is in progress.
  Future<void> _search() async {
    final gen = ++_generation;
    final hadLoaded = _hasLoadedOnce;
    setState(() {
      _validating = true;
      _error = null;
      if (!hadLoaded) _initialLoading = true;
    });
    try {
      final found = await widget.state.repo.searchFreelancers(
        query: _query.text,
        category: _selectedCategory,
      );
      if (!mounted || gen != _generation) return;
      setState(() {
        _results = found;
        _hasLoadedOnce = true;
        _initialLoading = false;
        _validating = false;
      });
    } catch (e) {
      if (!mounted || gen != _generation) return;
      final message = friendlyError(e);
      setState(() {
        _initialLoading = false;
        _validating = false;
        if (!hadLoaded) _error = message;
      });
      if (hadLoaded) {
        showErrorToast(context, 'Could not update results. Showing older matches.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = widget.state.categories;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 16, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Expanded(child: Text('Find a freelancer', style: AppText.h1)),
                  const SizedBox(width: 8),
                  CommandTrigger(onTap: widget.onOpenCommandMenu),
                ],
              ),
              const SizedBox(height: 4),
              const BalancedText(
                'Search by name, skill, category or what they wrote about themselves.',
                style: AppText.small,
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _query,
                hint: 'Try "carpenter", "logo design" or "Chanda"',
                prefixIcon: Icons.search_rounded,
                textInputAction: TextInputAction.search,
                onChanged: _onQueryChanged,
                onSubmitted: (_) => _search(),
                suffix: _query.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _query.clear();
                          _onQueryChanged('');
                        },
                        icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.textSecondary),
                      ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
            children: [
              AppChip(
                label: 'All categories',
                selected: _selectedCategory == null,
                icon: Icons.grid_view_rounded,
                onTap: () => _pickCategory(null),
              ),
              for (final cat in categories) ...[
                const SizedBox(width: 8),
                AppChip(
                  label: cat,
                  selected: _selectedCategory == cat,
                  onTap: () => _pickCategory(_selectedCategory == cat ? null : cat),
                ),
              ],
            ],
          ),
        ),
        ValidatingBar(active: _validating && _hasLoadedOnce),
        Expanded(child: _buildResults()),
      ],
    );
  }

  Widget _buildResults() {
    if (_initialLoading && !_hasLoadedOnce) {
      return const TileListSkeleton(count: 4, avatarSize: 52);
    }
    if (_error != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 42, color: AppColors.textTertiary),
              const SizedBox(height: 12),
              const BalancedText('Search failed', style: AppText.h2, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              BalancedText(_error!, style: AppText.bodyMuted, textAlign: TextAlign.center),
              const SizedBox(height: 18),
              AppButton(label: 'Try again', icon: Icons.refresh_rounded, expand: false, onPressed: _search),
            ],
          ),
        ),
      );
    }
    if (_results.isEmpty) {
      final hasFilter = _query.text.trim().isNotEmpty || _selectedCategory != null;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.person_search_outlined, size: 44, color: AppColors.textTertiary),
              const SizedBox(height: 14),
              BalancedText(hasFilter ? 'No freelancers match' : 'No freelancers yet', style: AppText.h2, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              BalancedText(
                hasFilter
                    ? 'Try a different word or pick another category.'
                    : 'Freelancers appear here as soon as they create an account.',
                style: AppText.bodyMuted,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final side = ((constraints.maxWidth - 660) / 2).clamp(16.0, 400.0);
        return ListView.separated(
          padding: EdgeInsets.fromLTRB(side, 8, side, 28),
          itemCount: _results.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 2, left: 4),
                child: Text(
                  _validating
                      ? 'Checking for freelancers...'
                      : '${_results.length} freelancer${_results.length == 1 ? '' : 's'} found',
                  style: AppText.small,
                ),
              );
            }
            final p = _results[index - 1];
            return _FreelancerCard(profile: p, onTap: () => widget.onOpenProfile(p));
          },
        );
      },
    );
  }
}

class _FreelancerCard extends StatelessWidget {
  const _FreelancerCard({required this.profile, required this.onTap});

  final Profile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = profile.fullName.isEmpty ? 'ZamGigs member' : profile.fullName;
    return SquircleBox(
      radius: 20,
      padding: const EdgeInsets.all(15),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UserAvatar(name: name, url: profile.avatarUrl, size: 52),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: AppText.h3, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (profile.category.isNotEmpty) CategoryBadge(label: profile.category, dense: true),
                    if (profile.portfolioUrl.isNotEmpty)
                      CategoryBadge(label: 'Portfolio', color: AppColors.teal, dense: true),
                  ],
                ),
                if (profile.bio.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(profile.bio, style: AppText.bodyMuted, maxLines: 2, overflow: TextOverflow.ellipsis),
                ],
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(top: 14, left: 6),
            child: Icon(Icons.chevron_right_rounded, color: AppColors.textTertiary),
          ),
        ],
      ),
    );
  }
}
