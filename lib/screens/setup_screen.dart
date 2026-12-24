import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/ui.dart';

/// Shown when the Supabase URL and key are not set at build time.
class SetupScreen extends StatelessWidget {
  const SetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BrandWordmark(size: 30),
                const SizedBox(height: 24),
                const BalancedText('Connect your Supabase project', style: AppText.h1),
                const SizedBox(height: 8),
                const BalancedText(
                  'ZamGigs keeps accounts, profiles, work posts and photos in Supabase. '
                  'This build has no Supabase URL or key yet, so it cannot sign in.',
                  style: AppText.bodyMuted,
                ),
                const SizedBox(height: 20),
                SquircleBox(
                  radius: Squircle.lg,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _Step(
                        number: '1',
                        title: 'Create a project',
                        body: 'Sign in at supabase.com/dashboard and create a free project.',
                      ),
                      const _Step(
                        number: '2',
                        title: 'Create the tables',
                        body: 'Open SQL Editor, paste and run every file in supabase/migrations in order '
                            '(0001, 0002, 0003). They create the tables, chat, rules and photo buckets.',
                      ),
                      const _Step(
                        number: '3',
                        title: 'Copy two values',
                        body: 'In Project Settings > API, copy the Project URL and the anon public key.',
                      ),
                      const _Step(
                        number: '4',
                        title: 'Run or build with those values',
                        body: '',
                        last: true,
                      ),
                      const SizedBox(height: 6),
                      const _Code(
                        'flutter run -d chrome \\\n'
                        '  --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \\\n'
                        '  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY',
                      ),
                      const SizedBox(height: 10),
                      const _Code(
                        'flutter build apk --release \\\n'
                        '  --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \\\n'
                        '  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY',
                      ),
                      const SizedBox(height: 10),
                      const _Code(
                        'flutter build web --release \\\n'
                        '  --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \\\n'
                        '  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.title,
    required this.body,
    this.last = false,
  });

  final String number;
  final String title;
  final String body;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: AppColors.red.withValues(alpha: 0.16),
              shape: Squircle.plain(9),
            ),
            child: Text(
              number,
              style: const TextStyle(color: AppColors.redLight, fontWeight: FontWeight.w800, fontSize: 13),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                if (body.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(body, style: AppText.bodyMuted),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Code extends StatelessWidget {
  const _Code(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return SquircleBox(
      color: AppColors.bg,
      radius: Squircle.sm,
      padding: const EdgeInsets.all(12),
      child: SizedBox(
        width: double.infinity,
        child: SelectableText(
          text,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 12,
            height: 1.5,
            color: AppColors.teal,
          ),
        ),
      ),
    );
  }
}
