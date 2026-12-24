import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/job_card.dart';
import '../widgets/ui.dart';

/// Clients post the work they need here and pick the category it belongs to.
/// Freelancers with that category see the post in their feed.
class CreateJobScreen extends StatefulWidget {
  const CreateJobScreen({super.key, required this.state});

  final AppState state;

  @override
  State<CreateJobScreen> createState() => CreateJobScreenState();
}

class CreateJobScreenState extends State<CreateJobScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _customCategory = TextEditingController();
  String? _category;
  bool _posting = false;
  bool _loadingJobs = true;
  List<JobPost> _myJobs = const [];

  @override
  void initState() {
    super.initState();
    _loadMyJobs();
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _customCategory.dispose();
    super.dispose();
  }

  Future<void> _loadMyJobs() async {
    setState(() => _loadingJobs = true);
    try {
      final list = await widget.state.repo.fetchMyJobPosts(widget.state.userId);
      if (!mounted) return;
      setState(() {
        _myJobs = list;
        _loadingJobs = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingJobs = false);
    }
  }

  void _reset() {
    _title.clear();
    _description.clear();
    _customCategory.clear();
    setState(() => _category = null);
  }

  Future<void> _submit() async {
    final title = _title.text.trim();
    if (title.length < 3) {
      showErrorToast(context, 'Say what you need in a few words.');
      return;
    }
    final categories = widget.state.categories;
    final category = categories.isEmpty ? _customCategory.text.trim() : (_category ?? '');
    if (category.isEmpty) {
      showErrorToast(context, 'Pick the category this work belongs to.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _posting = true);
    try {
      await widget.state.repo.createJobPost(
        clientId: widget.state.userId,
        title: title,
        description: _description.text,
        category: category,
      );
      if (!mounted) return;
      _reset();
      showInfoToast(context, 'Job post is live. Freelancers in $category can see it.');
      await _loadMyJobs();
    } catch (e) {
      if (mounted) showErrorToast(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  Future<void> _deleteJob(JobPost job) async {
    try {
      await widget.state.repo.deleteJobPost(job.id);
      if (!mounted) return;
      setState(() => _myJobs = _myJobs.where((j) => j.id != job.id).toList());
      showUndoToast(
        context,
        message: 'Job post removed.',
        onUndo: () async {
          try {
            await widget.state.repo.createJobPost(
              clientId: widget.state.userId,
              title: job.title,
              description: job.description,
              category: job.category,
            );
            await _loadMyJobs();
          } catch (e) {
            if (mounted) showErrorToast(context, friendlyError(e));
          }
        },
      );
    } catch (e) {
      if (mounted) showErrorToast(context, friendlyError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = widget.state.categories;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Post a job', style: AppText.h1),
              SizedBox(height: 3),
              Text('Say what you need. Freelancers in that category see it in their feed.', style: AppText.small),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final side = ((constraints.maxWidth - 660) / 2).clamp(16.0, 400.0);
              return ListView(
                padding: EdgeInsets.fromLTRB(side, 6, side, 30),
                children: [
                  SquircleBox(
                    radius: Squircle.xl,
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppTextField(
                          controller: _title,
                          label: 'What do you need?',
                          hint: 'e.g. Build a website for my bakery',
                          maxLength: 120,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 16),
                        AppTextField(
                          controller: _description,
                          label: 'Details',
                          hint: 'Explain the work, your budget, and when you need it done.',
                          maxLines: 5,
                          minLines: 4,
                          maxLength: 2000,
                        ),
                        const SizedBox(height: 16),
                        const Text('CATEGORY', style: AppText.label),
                        const SizedBox(height: 4),
                        const Text(
                          'Pick the category this work belongs to. Only freelancers in this category see the post in their feed.',
                          style: AppText.small,
                        ),
                        const SizedBox(height: 10),
                        if (categories.isEmpty)
                          AppTextField(
                            controller: _customCategory,
                            hint: 'Type the category, e.g. Graphic Design',
                            prefixIcon: Icons.category_outlined,
                            maxLength: 40,
                          )
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final cat in categories)
                                AppChip(
                                  label: cat,
                                  selected: _category == cat,
                                  color: AppColors.blue,
                                  onTap: () => setState(() => _category = _category == cat ? null : cat),
                                ),
                            ],
                          ),
                        if (_category != null) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              const Icon(Icons.work_outline_rounded, size: 15, color: AppColors.blue),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Freelancers in "$_category" will see this job in their feed.',
                                  style: AppText.small,
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 20),
                        AppButton(
                          label: _posting ? 'Posting...' : 'Post job',
                          icon: Icons.send_rounded,
                          color: AppColors.blue,
                          loading: _posting,
                          onPressed: _submit,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  Row(
                    children: [
                      const Text('Your job posts', style: AppText.h2),
                      const SizedBox(width: 8),
                      if (!_loadingJobs) Text('${_myJobs.length}', style: AppText.small),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_loadingJobs)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.blue),
                        ),
                      ),
                    )
                  else if (_myJobs.isEmpty)
                    SquircleBox(
                      color: AppColors.surface1,
                      radius: 20,
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          const Icon(Icons.work_outline_rounded, color: AppColors.textTertiary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'No job posts yet. Fill in the form above to tell freelancers what you need.',
                              style: AppText.bodyMuted,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final job in _myJobs) ...[
                      JobPostCard(
                        key: ValueKey(job.id),
                        job: job,
                        onDelete: () => _deleteJob(job),
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
