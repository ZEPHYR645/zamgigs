import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../theme.dart';
import 'ui.dart';

/// Work a client needs done. It shows in a freelancer's feed when the category
/// matches the freelancer's own category.
class JobPostCard extends StatelessWidget {
  const JobPostCard({super.key, required this.job, this.onMessage, this.onDelete});

  final JobPost job;
  final VoidCallback? onMessage;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final client = job.client;
    final name = (client?.fullName.isNotEmpty ?? false) ? client!.fullName : 'ZamGigs client';
    return SquircleBox(
      radius: 22,
      padding: const EdgeInsets.all(16),
      borderColor: AppColors.blue.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UserAvatar(name: name, url: client?.avatarUrl ?? '', size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: AppText.h3, maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.work_outline_rounded, size: 13, color: AppColors.blue),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Client looking for help · ${timeAgo(job.createdAt)}',
                            style: AppText.small,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (job.category.isNotEmpty) ...[
                const SizedBox(width: 8),
                CategoryBadge(label: job.category, color: AppColors.blue, dense: true),
              ],
              if (onDelete != null) ...[
                const SizedBox(width: 4),
                HitSlop(
                  tooltip: 'Delete job post',
                  onTap: onDelete,
                  child: const Padding(
                    padding: EdgeInsets.all(10),
                    child: Icon(Icons.delete_outline_rounded, size: 19, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Text(
            job.title,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              height: 1.2,
              letterSpacing: -0.25,
              fontFeatures: AppText.tnum,
            ),
          ),
          if (job.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(job.description, style: AppText.bodyMuted, maxLines: 6, overflow: TextOverflow.ellipsis),
          ],
          if (onMessage != null) ...[
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerLeft,
              child: AppButton(
                label: 'Message client',
                icon: Icons.chat_bubble_outline_rounded,
                kind: AppButtonKind.secondary,
                expand: false,
                onPressed: onMessage,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
