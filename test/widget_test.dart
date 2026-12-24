import 'package:flutter_test/flutter_test.dart';

import 'package:zamgigs/main.dart';
import 'package:zamgigs/state/settings.dart';

void main() {
  testWidgets('ZamGigs starts', (tester) async {
    await tester.pumpWidget(ZamGigsApp(settings: AppSettings()));
    await tester.pump();
    // Without Supabase build values the app shows the setup screen.
    expect(find.text('Connect your Supabase project'), findsOneWidget);
  });
}
