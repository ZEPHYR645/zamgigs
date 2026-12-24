import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'skeleton.dart';
import 'ui.dart';

/// Shows which clients referred other clients to a freelancer. A client who is
/// viewing can add a referral for another client.
class ReferralsSection extends StatefulWidget {
  const ReferralsSection({
    super.key,
    required this.state,
    required this.freelancerId,
    this.canRefer = false,
  });

  final AppState state;
  final String freelancerId;

  /// True when the viewer is a client and can refer another client.
  final bool canRefer;

  @override
  State<ReferralsSection> createState() => _ReferralsSectionState();
}

class _ReferralsSectionState extends State<ReferralsSection> {
  List<Referral> _referrals = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ReferralsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.freelancerId != widget.freelancerId) _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.state.repo.fetchReferralsForFreelancer(widget.freelancerId);
      if (!mounted) return;
      setState(() {
        _referrals = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = friendlyError(e);
      });
    }
  }

  Future<void> _openReferSheet() async {
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReferClientSheet(
        state: widget.state,
        freelancerId: widget.freelancerId,
      ),
    );
    if (!mounted) return;
    if (sent == true) {
      showInfoToast(context, 'Referral sent. The freelancer can see it now.');
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.diversity_3_rounded, size: 20, color: AppColors.teal),
            const SizedBox(width: 8),
            const Expanded(child: Text('Referrals', style: AppText.h2)),
            if (!_loading && _error == null)
              Text('${_referrals.length}', style: AppText.small),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          widget.canRefer
              ? 'Know another client who needs this freelancer? Refer them here. The freelancer will see that you sent them.'
              : 'Clients who sent other clients to this freelancer.',
          style: AppText.small,
        ),
        if (widget.canRefer) ...[
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: 'Refer a client',
              icon: Icons.person_add_alt_1_rounded,
              expand: false,
              color: AppColors.tealDeep,
              onPressed: _openReferSheet,
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (_loading)
          const TileListSkeleton(count: 2, avatarSize: 38)
        else if (_error != null)
          SquircleBox(
            radius: 18,
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Referrals could not load. Run the new database file, then try again.',
                    style: AppText.small,
                  ),
                ),
                const SizedBox(width: 8),
                AppButton(
                  label: 'Retry',
                  kind: AppButtonKind.secondary,
                  expand: false,
                  onPressed: _load,
                ),
              ],
            ),
          )
        else if (_referrals.isEmpty)
          SquircleBox(
            radius: 18,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.handshake_outlined, size: 22, color: AppColors.textTertiary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.canRefer
                        ? 'No referrals yet. Be the first client to refer someone.'
                        : 'No client referrals yet.',
                    style: AppText.bodyMuted,
                  ),
                ),
              ],
            ),
          )
        else
          for (final referral in _referrals) ...[
            _ReferralCard(referral: referral),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _ReferralCard extends StatelessWidget {
  const _ReferralCard({required this.referral});

  final Referral referral;

  String _name(Profile? p) {
    final n = p?.fullName.trim() ?? '';
    return n.isEmpty ? 'ZamGigs client' : n;
  }

  @override
  Widget build(BuildContext context) {
    final referrer = _name(referral.referrer);
    final referred = _name(referral.referred);
    return SquircleBox(
      radius: 18,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UserAvatar(name: referrer, url: referral.referrer?.avatarUrl ?? '', size: 34),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(referrer, style: AppText.h3.copyWith(fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 1),
                    const Text('referred', style: AppText.small),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_rounded, size: 16, color: AppColors.teal),
              const SizedBox(width: 8),
              UserAvatar(name: referred, url: referral.referred?.avatarUrl ?? '', size: 34),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(referred, style: AppText.h3.copyWith(fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 1),
                    Text(timeAgo(referral.createdAt), style: AppText.small),
                  ],
                ),
              ),
            ],
          ),
          if (referral.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('"${referral.note}"', style: AppText.bodyMuted.copyWith(fontStyle: FontStyle.italic)),
          ],
        ],
      ),
    );
  }
}

/// Sheet where a client picks another client and adds an optional note.
class ReferClientSheet extends StatefulWidget {
  const ReferClientSheet({
    super.key,
    required this.state,
    required this.freelancerId,
  });

  final AppState state;
  final String freelancerId;

  @override
  State<ReferClientSheet> createState() => _ReferClientSheetState();
}

class _ReferClientSheetState extends State<ReferClientSheet> {
  final _query = TextEditingController();
  final _note = TextEditingController();
  Timer? _debounce;
  List<Profile> _clients = const [];
  Profile? _selected;
  bool _loading = true;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadClients();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    _note.dispose();
    super.dispose();
  }

  void _onQueryChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _loadClients);
  }

  Future<void> _loadClients() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final found = await widget.state.repo.fetchClients(
        excludeId: widget.state.userId,
        query: _query.text,
      );
      if (!mounted) return;
      setState(() {
        _clients = found;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = friendlyError(e);
      });
    }
  }

  Future<void> _send() async {
    final target = _selected;
    if (target == null || _sending) return;
    setState(() => _sending = true);
    try {
      await widget.state.repo.createReferral(
        freelancerId: widget.freelancerId,
        referrerId: widget.state.userId,
        referredId: target.id,
        note: _note.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      showErrorToast(context, 'Referral not sent. ${friendlyError(e)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final height = ((media.size.height - media.viewInsets.bottom) * 0.82).clamp(300.0, 760.0);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Material(
        color: AppColors.surface1,
        shape: const RoundedSuperellipseBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Squircle.xl)),
          side: BorderSide(color: AppColors.border, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: height,
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 8, 4),
                  child: Row(
                    children: [
                      const Expanded(child: Text('Refer a client', style: AppText.h2)),
                      HitSlop(
                        tooltip: 'Close',
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          decoration: ShapeDecoration(
                            color: AppColors.surface2,
                            shape: Squircle.of(Squircle.sm),
                          ),
                          child: const Icon(Icons.close_rounded, size: 18, color: AppColors.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(18, 0, 18, 10),
                  child: Text(
                    'Pick a client who needs this freelancer. They will see your name on the freelancer profile.',
                    style: AppText.small,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: AppTextField(
                    controller: _query,
                    hint: 'Search clients by name',
                    prefixIcon: Icons.search_rounded,
                    onChanged: _onQueryChanged,
                    onSubmitted: (_) => _loadClients(),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(child: _buildClientList()),
                if (_selected != null) ...[
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                    child: AppTextField(
                      controller: _note,
                      label: 'Note (optional)',
                      hint: 'Why should they talk to this freelancer?',
                      maxLines: 2,
                      minLines: 1,
                      maxLength: 300,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: AppButton(
                      label: _sending ? 'Sending...' : 'Send referral',
                      icon: Icons.send_rounded,
                      loading: _sending,
                      color: AppColors.tealDeep,
                      onPressed: _selected == null ? null : _send,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildClientList() {
    if (_loading) {
      return const TileListSkeleton(count: 3, avatarSize: 42);
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BalancedText(_error!, style: AppText.small, textAlign: TextAlign.center),
              const SizedBox(height: 10),
              AppButton(label: 'Try again', icon: Icons.refresh_rounded, expand: false, onPressed: _loadClients),
            ],
          ),
        ),
      );
    }
    if (_clients.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: BalancedText(
            _query.text.trim().isEmpty
                ? 'No other clients yet. When more clients join, you can refer them.'
                : 'No clients match that name.',
            style: AppText.bodyMuted,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
      itemCount: _clients.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final c = _clients[index];
        final selected = _selected?.id == c.id;
        final name = c.fullName.isEmpty ? 'ZamGigs client' : c.fullName;
        return SquircleBox(
          radius: 16,
          color: selected ? AppColors.teal.withValues(alpha: 0.14) : AppColors.surface2,
          borderColor: selected ? AppColors.teal : AppColors.border,
          padding: const EdgeInsets.all(11),
          onTap: () => setState(() => _selected = selected ? null : c),
          child: Row(
            children: [
              UserAvatar(name: name, url: c.avatarUrl, size: 38),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: AppText.h3.copyWith(fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                    if (c.bio.isNotEmpty)
                      Text(c.bio, style: AppText.small, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              Icon(
                selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                size: 21,
                color: selected ? AppColors.teal : AppColors.textTertiary,
              ),
            ],
          ),
        );
      },
    );
  }
}
