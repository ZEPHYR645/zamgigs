import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:zamgigs/models.dart';
import 'package:zamgigs/state/settings.dart';
import 'package:zamgigs/theme.dart';
import 'package:zamgigs/utils/blurhash.dart';
import 'package:zamgigs/utils/ids.dart';
import 'package:zamgigs/widgets/command_menu.dart';
import 'package:zamgigs/widgets/post_card.dart';
import 'package:zamgigs/widgets/ui.dart';

Widget _host(Widget child) => MaterialApp(theme: AppTheme.dark(), home: Scaffold(body: child));

void main() {
  testWidgets('command menu filters and runs the chosen action', (tester) async {
    var ran = '';
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => Center(
            child: AppButton(
              label: 'Open',
              expand: false,
              onPressed: () => showCommandMenu(context, [
                AppCommand(
                  id: 'feed',
                  label: 'Go to Feed',
                  icon: Icons.home_rounded,
                  onRun: () => ran = 'feed',
                ),
                AppCommand(
                  id: 'messages',
                  label: 'Go to Messages',
                  icon: Icons.chat_bubble_rounded,
                  onRun: () => ran = 'messages',
                ),
              ]),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Go to Feed'), findsOneWidget);
    expect(find.text('Go to Messages'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'mess');
    await tester.pump();
    expect(find.text('Go to Feed'), findsNothing);
    expect(find.text('Go to Messages'), findsOneWidget);

    await tester.tap(find.text('Go to Messages'));
    await tester.pumpAndSettle();
    expect(ran, 'messages');
    expect(find.text('Go to Messages'), findsNothing);
  });

  testWidgets('undo toast runs the undo action', (tester) async {
    var undone = false;
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => Center(
            child: AppButton(
              label: 'Save',
              expand: false,
              onPressed: () => showUndoToast(
                context,
                message: 'Profile saved.',
                onUndo: () async {
                  undone = true;
                },
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Profile saved.'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(undone, isTrue);
    expect(find.text('Profile saved.'), findsNothing);
  });

  testWidgets('undo toast closes on its own after its time', (tester) async {
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => Center(
            child: AppButton(
              label: 'Save',
              expand: false,
              onPressed: () => showUndoToast(
                context,
                message: 'Profile saved.',
                onUndo: () {},
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Undo'), findsOneWidget);

    await tester.pump(const Duration(seconds: 6));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Profile saved.'), findsNothing);
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('balanced headline wraps without an error', (tester) async {
    await tester.pumpWidget(
      _host(
        const Center(
          child: SizedBox(
            width: 300,
            child: BalancedText(
              'Find work and talent all across Zambia today',
              style: AppText.h2,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Find work and talent all across Zambia today'), findsOneWidget);
  });

  test('idempotency keys are unique and photo blur hashes are made', () async {
    final first = newIdempotencyKey();
    final second = newIdempotencyKey();
    expect(first, isNot(second));
    expect(first.length, 32);

    final photo = img.Image(width: 24, height: 16);
    img.fill(photo, color: img.ColorRgb8(220, 40, 40));
    final bytes = img.encodeJpg(photo);
    final hash = await computeImageBlurHash(bytes);
    expect(hash, isNotEmpty);
    expect(hash.length, 28);
  });

  test('post counts, job posts and referrals parse from maps', () {
    final post = WorkPost.fromMap({
      'id': 'p1',
      'author_id': 'u1',
      'title': 'Table',
      'description': 'Mukwa wood',
      'category': 'Carpentry',
      'created_at': '2026-01-01T00:00:00Z',
      'post_likes': [
        {'count': 3},
      ],
      'post_comments': [
        {'count': 2},
      ],
      'author': {'id': 'u1', 'role': 'freelancer', 'full_name': 'Chanda Mwale'},
    });
    expect(post.likeCount, 3);
    expect(post.commentCount, 2);
    expect(post.author?.fullName, 'Chanda Mwale');

    final updated = post.copyWith(likedByMe: true, savedByMe: true, likeCount: 4, commentCount: 5);
    expect(updated.likedByMe, isTrue);
    expect(updated.savedByMe, isTrue);
    expect(updated.likeCount, 4);
    expect(updated.commentCount, 5);

    final job = JobPost.fromMap({
      'id': 'j1',
      'client_id': 'c1',
      'title': 'Need a website',
      'description': 'Bakery site',
      'category': 'IT Expert',
      'client': {'id': 'c1', 'role': 'client', 'full_name': 'Client One'},
    });
    expect(job.category, 'IT Expert');
    expect(job.client?.isClient, isTrue);

    final referral = Referral.fromMap({
      'id': 'r1',
      'freelancer_id': 'f1',
      'referrer_id': 'c1',
      'referred_id': 'c2',
      'note': 'Fast worker',
      'referrer': {'id': 'c1', 'role': 'client', 'full_name': 'Ref One'},
      'referred': {'id': 'c2', 'role': 'client', 'full_name': 'Ref Two'},
    });
    expect(referral.referrer?.fullName, 'Ref One');
    expect(referral.referred?.fullName, 'Ref Two');
    expect(referral.note, 'Fast worker');
  });

  testWidgets('post card shows like, comment, share and save actions', (tester) async {
    final post = WorkPost(
      id: 'p1',
      authorId: 'u1',
      title: 'Hand-made table',
      description: 'Mukwa wood',
      imageUrl: '',
      category: 'Carpentry',
      createdAt: DateTime(2026, 1, 1),
      likeCount: 3,
      commentCount: 2,
    );
    await tester.pumpWidget(
      SettingsScope(
        settings: AppSettings(),
        child: _host(const SizedBox.shrink()),
      ),
    );
    await tester.pumpWidget(
      SettingsScope(
        settings: AppSettings(),
        child: _host(SingleChildScrollView(child: PostCard(post: post))),
      ),
    );
    await tester.pump();
    expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);
    expect(find.byIcon(Icons.mode_comment_outlined), findsOneWidget);
    expect(find.byIcon(Icons.ios_share_rounded), findsOneWidget);
    expect(find.byIcon(Icons.bookmark_border_rounded), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });
}
