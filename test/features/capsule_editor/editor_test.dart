import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/api/session.dart';
import 'package:time_capsule/core/errors/app_error.dart';
import 'package:time_capsule/core/routing/app_router.dart';
import 'package:time_capsule/features/capsule_editor/domain/capsule_draft.dart';
import 'package:time_capsule/features/capsule_editor/providers.dart';
import 'package:time_capsule/features/profile/domain/profile_repository.dart';
import 'package:time_capsule/features/profile/providers.dart';
import 'package:time_capsule/main.dart';

class FakeDrafts implements CapsuleEditorRepository {
  final saved = <DraftInput>[];
  final deleted = <String>[];
  Object? failNextSave;
  Object? fetchError;
  CapsuleDraft stored = const CapsuleDraft(id: 'c1', status: 'draft', title: 'For future me', category: Category.personal, message: 'Hello');

  @override
  Future<CapsuleDraft> fetch(String id) async {
    if (fetchError != null) throw fetchError!;
    return stored;
  }

  Future<CapsuleDraft> _save(DraftInput input) async {
    if (failNextSave case final e?) {
      failNextSave = null;
      throw e;
    }
    saved.add(input);
    return stored = CapsuleDraft(id: 'c1', status: 'draft', title: input.title, category: input.category, customLabel: input.customLabel, message: input.message, recipient: stored.recipient);
  }

  @override
  Future<CapsuleDraft> create(DraftInput input) => _save(input);

  @override
  Future<CapsuleDraft> update(String id, DraftInput input) => _save(input);

  @override
  Future<void> delete(String id) async => deleted.add(id);

  final recipientCalls = <String>[];
  Object? recipientError;

  @override
  Future<CapsuleDraft> setRecipient(String id, RecipientInput input) async {
    if (recipientError != null) throw recipientError!;
    recipientCalls.add(input.isSelf ? 'self' : '${input.name}|${input.email}');
    return stored = stored.copyWith(recipient: Recipient(isSelf: input.isSelf, name: input.name ?? 'Rina', email: input.email ?? 'rina@example.com'));
  }

  @override
  Future<CapsuleDraft> clearRecipient(String id) async {
    recipientCalls.add('clear');
    return stored = stored.copyWith(recipient: null);
  }
}

class SignedIn implements SessionApi {
  @override
  Future<String?> refresh() async => 'access';

  @override
  Future<void> logout() async {}
}

class FakeProfiles implements ProfileRepository {
  @override
  Future<Profile> fetch() async => const Profile(fullName: 'Rina', email: 'rina@example.com', homeTimeZone: 'UTC', remindersEnabled: true);

  @override
  Future<Profile> update({String? fullName, bool? remindersEnabled, String? homeTimeZone}) => fetch();

  @override
  Future<String> changePassword(String currentPassword, String newPassword) async => 'a';

  @override
  Future<List<String>> timeZones() async => const ['UTC'];
}

void main() {
  late FakeDrafts drafts;

  Future<void> start(WidgetTester tester, String location) async {
    tester.view.physicalSize = const Size(1280, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sessionApiProvider.overrideWithValue(SignedIn()),
        profileRepositoryProvider.overrideWithValue(FakeProfiles()),
        capsuleEditorRepositoryProvider.overrideWithValue(drafts),
        initialLocationProvider.overrideWithValue(location),
      ],
      child: const TimeCapsuleApp(),
    ));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextField, label);

  setUp(() => drafts = FakeDrafts());

  testWidgets('Counter appears when the title reaches 64 characters', (tester) async {
    await start(tester, '/capsules/new');
    await tester.enterText(field('Title'), 'x' * 63);
    await tester.pump();
    expect(find.text('63 / 80'), findsNothing);
    await tester.enterText(field('Title'), 'x' * 64);
    await tester.pump();
    expect(find.text('64 / 80'), findsOneWidget);
  });

  testWidgets('Create a Draft with title, Category and Message', (tester) async {
    await start(tester, '/capsules/new');
    await tester.enterText(field('Title'), 'For future me');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Personal'));
    await tester.enterText(field('Message'), 'Hello');
    await tester.tap(find.widgetWithText(FilledButton, 'Save draft'));
    await tester.pumpAndSettle();
    final input = drafts.saved.single;
    expect([input.title, input.category, input.message], ['For future me', Category.personal, 'Hello']);
    expect(find.widgetWithText(TextButton, 'Delete draft'), findsOneWidget);
  });

  testWidgets('Other asks for a Custom Label', (tester) async {
    await start(tester, '/capsules/new');
    expect(field('Custom label'), findsNothing);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Other'));
    await tester.pump();
    expect(field('Custom label'), findsOneWidget);
  });

  testWidgets('Server limit lands on the right field', (tester) async {
    drafts.failNextSave = const ValidationError('VALIDATION', ['title']);
    await start(tester, '/capsules/new');
    await tester.enterText(field('Title'), 'Hi');
    await tester.tap(find.widgetWithText(FilledButton, 'Save draft'));
    await tester.pumpAndSettle();
    final title = tester.widget<TextField>(field('Title'));
    expect(title.decoration!.errorText, 'Use at most 80 characters.');
  });

  testWidgets('Offline: a retry banner shows and the unsaved text is kept', (tester) async {
    drafts.failNextSave = const OfflineError();
    await start(tester, '/capsules/new');
    await tester.enterText(field('Message'), 'Unsaved words');
    await tester.tap(find.widgetWithText(FilledButton, 'Save draft'));
    await tester.pumpAndSettle();
    expect(find.textContaining("You're offline"), findsOneWidget);
    expect(find.text('Unsaved words'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Retry'));
    await tester.pumpAndSettle();
    expect(drafts.saved.single.message, 'Unsaved words');
    expect(find.textContaining("You're offline"), findsNothing);
  });

  testWidgets('Delete a Draft only after confirming', (tester) async {
    await start(tester, '/capsules/c1/edit');
    expect(find.text('For future me'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Delete draft'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();
    expect(drafts.deleted, isEmpty);
    await tester.tap(find.widgetWithText(TextButton, 'Delete draft'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(drafts.deleted, ['c1']);
    expect(find.text('Profile settings'), findsOneWidget);
  });

  testWidgets('A Draft that is not yours shows "Capsule not found"', (tester) async {
    drafts.fetchError = const NotFoundError();
    await start(tester, '/capsules/zzz/edit');
    expect(find.text('Capsule not found'), findsOneWidget);
  });

  group('Recipient', () {
    Future<void> chooseSomeoneElse(WidgetTester tester, {String name = '', String email = ''}) async {
      await tester.tap(find.widgetWithText(ChoiceChip, 'Someone else'));
      await tester.pump();
      await tester.enterText(field('Recipient name'), name);
      await tester.enterText(field('Recipient email'), email);
    }

    Future<void> save(WidgetTester tester) async {
      await tester.tap(find.widgetWithText(FilledButton, 'Save draft'));
      await tester.pumpAndSettle();
    }

    testWidgets('Save a Draft with no Recipient: nothing is sent for it', (tester) async {
      await start(tester, '/capsules/new');
      await tester.enterText(field('Title'), 'Hi');
      await save(tester);
      expect(drafts.saved, hasLength(1));
      expect(drafts.recipientCalls, isEmpty);
    });

    testWidgets('Add the Recipient later', (tester) async {
      await start(tester, '/capsules/c1/edit');
      await chooseSomeoneElse(tester, name: 'Sam', email: 'Sam@Example.com');
      await save(tester);
      expect(drafts.recipientCalls, ['Sam|Sam@Example.com']);
    });

    testWidgets('Half-filled Recipient: the rest is saved, no Recipient, inline email error', (tester) async {
      await start(tester, '/capsules/c1/edit');
      await chooseSomeoneElse(tester, name: 'Sam');
      await save(tester);
      expect(drafts.saved, hasLength(1));
      expect(drafts.recipientCalls, isEmpty);
      expect(tester.widget<TextField>(field('Recipient email')).decoration!.errorText, 'Enter a valid email.');
    });

    testWidgets("Own email under Someone else: \"That's your own email. Choose 'Myself' instead.\"", (tester) async {
      drafts.recipientError = const ValidationError('RECIPIENT_IS_OWNER', ['recipientEmail']);
      await start(tester, '/capsules/c1/edit');
      await chooseSomeoneElse(tester, name: 'Me', email: ' Rina@Example.com ');
      await save(tester);
      expect(tester.widget<TextField>(field('Recipient email')).decoration!.errorText, "That's your own email. Choose 'Myself' instead.");
    });

    testWidgets('Switch to Myself, then clear', (tester) async {
      drafts.stored = drafts.stored.copyWith(recipient: const Recipient(isSelf: false, name: 'Sam', email: 'sam@example.com'));
      await start(tester, '/capsules/c1/edit');
      expect(tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Someone else')).selected, isTrue);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Myself'));
      await save(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Not yet'));
      await save(tester);
      expect(drafts.recipientCalls, ['self', 'clear']);
    });
  });
}
