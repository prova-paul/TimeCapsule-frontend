import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/theme/app_theme.dart';
import 'package:time_capsule/core/api/session.dart';
import 'dart:async';
import 'dart:typed_data';

import 'package:time_capsule/core/errors/app_error.dart';
import 'package:time_capsule/core/files/image_picker.dart';
import 'package:time_capsule/core/routing/app_router.dart';
import 'package:time_capsule/core/widgets/page_header.dart';
import 'package:time_capsule/features/capsule_editor/domain/capsule_draft.dart';
import 'package:time_capsule/features/ai_assistant/domain/ai_repository.dart';
import 'package:time_capsule/features/ai_assistant/providers.dart';
import 'package:time_capsule/features/capsule_editor/providers.dart';
import 'package:time_capsule/features/profile/domain/profile_repository.dart';
import 'package:time_capsule/features/profile/providers.dart';
import 'package:time_capsule/features/timeline/domain/timeline_repository.dart';
import 'package:time_capsule/features/timeline/providers.dart';
import 'package:time_capsule/main.dart';

class FakeDrafts implements CapsuleEditorRepository {
  final saved = <DraftInput>[];
  final deleted = <String>[];
  Object? failNextSave;
  Object? fetchError;
  CapsuleDraft stored = const CapsuleDraft(id: 'c1', status: 'draft', title: 'For future me', category: Category.personal, message: 'Hello', ownerName: 'Rina');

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
    return stored = CapsuleDraft(id: 'c1', status: 'draft', title: input.title, category: input.category, customLabel: input.customLabel, message: input.message, openingDate: input.openingDate, openingTime: input.openingTime, recipient: stored.recipient, ownerName: stored.ownerName);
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

  var sealCalls = 0;
  Object? sealError;

  @override
  Future<void> seal(String id) async {
    if (sealError != null) throw sealError!;
    sealCalls++;
    stored = CapsuleDraft(id: id, status: 'sealed', title: stored.title, openingDate: stored.openingDate, openingTime: stored.openingTime, recipient: stored.recipient, ownerName: stored.ownerName);
  }

  final added = <String>[];
  final photoTexts = <String>[];
  var inFlight = 0, maxInFlight = 0;
  Completer<void>? gate;
  final failNames = <String, Object>{};

  @override
  Future<PhotoItem> addPhoto(String id, PickedImage image, {void Function(double)? onProgress}) async {
    inFlight++;
    maxInFlight = inFlight > maxInFlight ? inFlight : maxInFlight;
    try {
      if (gate != null) await gate!.future;
      if (failNames[image.name] case final e?) throw e;
      onProgress?.call(1);
      added.add(image.name);
      return PhotoItem(id: 'p-${image.name}', url: 'https://r2.test/${image.name}');
    } finally {
      inFlight--;
    }
  }

  @override
  Future<PhotoItem> updatePhoto(String capsuleId, String photoId, {String? caption, String? description}) async {
    photoTexts.add('$photoId|$caption|$description');
    return PhotoItem(id: photoId, url: 'u', caption: caption, description: description);
  }

  final covers = <String>[];
  Object? coverError;

  @override
  Future<CapsuleDraft> uploadCover(String id, PickedImage image, {void Function(double)? onProgress}) async {
    if (coverError != null) throw coverError!;
    onProgress?.call(1);
    covers.add(image.name);
    return stored = stored.copyWith(coverUrl: 'https://r2.test/covers/$id/cover.png');
  }

  @override
  Future<CapsuleDraft> clearRecipient(String id) async {
    recipientCalls.add('clear');
    return stored = stored.copyWith(recipient: null);
  }
}

class FakeAi implements AiRepository {
  final calls = <GenerationInput>[];
  Object? error;

  @override
  Future<Generation> generate(GenerationInput input) async {
    if (error != null) throw error!;
    calls.add(input);
    return Generation(text: 'Suggestion ${calls.length}', remainingToday: 20 - calls.length);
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
  Future<Profile> uploadAvatar(PickedImage image) => fetch();

  @override
  Future<List<String>> timeZones() async => const ['UTC'];
}

/// Empty Timeline so the signed-in home renders without the network.
class EmptyTimeline implements TimelineRepository {
  @override
  Future<TimelinePage> page(TimelineQuery query, {String? cursor}) async => const TimelinePage(items: []);
}

void main() {
  late FakeDrafts drafts;
  late FakeAi ai;
  PickedImage? picked;
  var pickedMany = <PickedImage>[];

  Future<void> start(WidgetTester tester, String location) async {
    tester.view.physicalSize = const Size(1280, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sessionApiProvider.overrideWithValue(SignedIn()),
        profileRepositoryProvider.overrideWithValue(FakeProfiles()),
        timelineRepositoryProvider.overrideWithValue(EmptyTimeline()),
        capsuleEditorRepositoryProvider.overrideWithValue(drafts),
        aiRepositoryProvider.overrideWithValue(ai),
        imagePickerProvider.overrideWithValue(() async => picked),
        imagesPickerProvider.overrideWithValue(() async => pickedMany),
        initialLocationProvider.overrideWithValue(location),
      ],
      child: const TimeCapsuleApp(),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('Category chips are readable: plum text until chosen, white on rose when chosen', (tester) async {
    await start(tester, '/capsules/new');
    // The chip hands its label style down through DefaultTextStyle.
    Color? colorOf(String label) =>
        DefaultTextStyle.of(tester.element(find.descendant(of: find.widgetWithText(ChoiceChip, label), matching: find.text(label)))).style.color;
    expect(colorOf('Personal'), AppColors.text);
    await tester.tap(find.text('Personal'));
    await tester.pumpAndSettle();
    expect(colorOf('Personal'), AppColors.surface);
  });

  testWidgets('On a phone the Save / Seal bar steps aside while the keyboard is open, so it never covers the field', (tester) async {
    await start(tester, '/capsules/new');
    tester.view.physicalSize = const Size(412, 915);
    await tester.pumpAndSettle();
    expect(find.text('Save draft'), findsOneWidget);

    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pumpAndSettle();
    expect(find.text('Save draft'), findsNothing);

    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(find.text('Save draft'), findsOneWidget);
  });

  /// The field under its label above (LabeledField).
  Finder field(String label) => find.descendant(of: find.widgetWithText(LabeledField, label), matching: find.byType(TextField));

  setUp(() {
    drafts = FakeDrafts();
    ai = FakeAi();
  });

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
    await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
    await tester.pumpAndSettle();
    expect(drafts.deleted, isEmpty);
    await tester.tap(find.widgetWithText(TextButton, 'Delete draft'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(drafts.deleted, ['c1']);
    expect(find.text('Your capsules'), findsOneWidget);
  });

  testWidgets('A Draft that is not yours shows "Capsule not found"', (tester) async {
    drafts.fetchError = const NotFoundError();
    await start(tester, '/capsules/zzz/edit');
    expect(find.text('Capsule not found'), findsOneWidget);
  });

  group('Recipient', () {
    Future<void> chooseSomeoneElse(WidgetTester tester, {String name = '', String email = ''}) async {
      await tester.tap(find.text('Someone else'));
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
      expect(tester.getSemantics(find.text('Someone else')), isSemantics(isChecked: true));
      await tester.tap(find.text('Myself'));
      await save(tester);
      // On the phone layout the radios can sit under the floating action bar; bring them to mid-screen first.
      await Scrollable.ensureVisible(tester.element(find.text('Not yet')), alignment: .5);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Not yet'));
      await save(tester);
      expect(drafts.recipientCalls, ['self', 'clear']);
    });
  });

  group('Cover', () {
    PickedImage image(String mime, int size) => PickedImage(name: 'cover', bytes: Uint8List(size), mimeType: mime);

    Future<void> addCover(WidgetTester tester) async {
      await tester.tap(find.text('Upload a cover photo'));
      await tester.pumpAndSettle();
    }

    testWidgets('Matches the mobile design: a Draft chip by the title, the empty cover box is the upload button', (tester) async {
      await start(tester, '/capsules/c1/edit');
      expect(find.descendant(of: find.byKey(const Key('draft-chip')), matching: find.text('Draft')), findsOneWidget);
      final box = find.byKey(const Key('editor-cover'));
      expect(find.descendant(of: box, matching: find.text('Upload a cover photo')), findsOneWidget);
      expect(find.descendant(of: box, matching: find.text('JPG, PNG or WebP, up to 10 MB')), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Add cover'), findsNothing);
    });

    testWidgets('A Draft without a cover shows the placeholder; adding one shows it 16:9', (tester) async {
      picked = image('image/png', 1000);
      await start(tester, '/capsules/c1/edit');
      expect(find.text('Upload a cover photo'), findsOneWidget); // the empty box
      await addCover(tester);
      expect(drafts.covers, ['cover']);
      final img = tester.widget<Image>(find.byType(Image));
      expect((img.image as NetworkImage).url, 'https://r2.test/covers/c1/cover.png');
      expect(img.fit, BoxFit.cover);
      expect(find.widgetWithText(FilledButton, 'Change cover'), findsOneWidget);
    });

    for (final (name, file, text) in [
      ('wrong type', ('image/gif', 1000), 'Not JPG, PNG or WebP'),
      ('too large', ('image/jpeg', 10 * 1024 * 1024 + 1), 'Larger than 10 MB'),
    ]) {
      testWidgets('Rejected before upload: $name', (tester) async {
        picked = image(file.$1, file.$2);
        await start(tester, '/capsules/c1/edit');
        await addCover(tester);
        expect(find.text(text), findsOneWidget);
        expect(drafts.covers, isEmpty);
      });
    }

    testWidgets('The server reason is shown too', (tester) async {
      picked = image('image/png', 1000);
      drafts.coverError = const FileRejectedError(FileRejectReason.wrongType);
      await start(tester, '/capsules/c1/edit');
      await addCover(tester);
      expect(find.text('Not JPG, PNG or WebP'), findsOneWidget);
    });
  });

  group('Seal', () {
    Future<void> tapSeal(WidgetTester tester) async {
      await tester.tap(find.widgetWithText(FilledButton, 'Seal capsule'));
      await tester.pumpAndSettle();
    }

    testWidgets('Seal to someone else: the dialog warns about no contact; cancel keeps the Draft', (tester) async {
      drafts.stored = drafts.stored.copyWith(recipient: const Recipient(isSelf: false, name: 'Sam', email: 'sam@example.com'));
      await start(tester, '/capsules/c1/edit');
      await tapSeal(tester);
      expect(find.textContaining("TimeCapsule won't contact sam@example.com. Make sure they know."), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(drafts.sealCalls, 0);
    });

    testWidgets('Invite Message: after sealing for someone else, a "Let Sam know" panel with copyable text and no title or date', (tester) async {
      drafts.stored = drafts.stored.copyWith(recipient: const Recipient(isSelf: false, name: 'Sam', email: 'sam@example.com'));
      await start(tester, '/capsules/c1/edit');
      await tapSeal(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Seal'));
      await tester.pumpAndSettle();
      expect(find.text('Let Sam know'), findsOneWidget);
      final text = tester.widget<SelectableText>(find.byType(SelectableText)).data!;
      expect(text, startsWith("Hi Sam, I've sealed a TimeCapsule message for you. It will open on a date I picked. To read it when it opens, sign up with this email: sam@example.com"));
      expect(text, contains('/sign-up'));
      expect(text, endsWith('— Rina'));
      expect(text, isNot(contains('For future me')));
      expect(find.widgetWithText(FilledButton, 'Copy invite'), findsOneWidget);
    });

    testWidgets('Missing fields: the editor marks each one', (tester) async {
      drafts.sealError = const ValidationError('MISSING_FIELDS', ['cover', 'message']);
      await start(tester, '/capsules/c1/edit');
      await tapSeal(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Seal'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field('Message')).decoration!.errorText, 'Required to seal.');
      expect(find.text('Add a cover to seal.'), findsOneWidget);
    });

    testWidgets('A sealed Capsule offers no edit controls', (tester) async {
      drafts.stored = drafts.stored.copyWith(recipient: const Recipient(isSelf: true, name: 'Rina', email: 'rina@example.com'));
      await start(tester, '/capsules/c1/edit');
      await tapSeal(tester);
      expect(find.textContaining("won't contact"), findsNothing);
      await tester.tap(find.widgetWithText(FilledButton, 'Seal'));
      await tester.pumpAndSettle();
      expect(drafts.sealCalls, 1);
      expect(find.textContaining('know'), findsNothing); // Self-addressed: no Invite Message panel
      expect(find.textContaining('This capsule is sealed'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Save draft'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      // A Midnight confirmation card that leads to the sealed Capsule.
      expect(find.byKey(const Key('sealed-card')), findsOneWidget);
      await tester.tap(find.text('View capsule'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sealed-card')), findsNothing);
    });

    testWidgets('Stale tab: saving a sealed Capsule shows the approved text and drops edits', (tester) async {
      drafts.failNextSave = const NotDraftError();
      await start(tester, '/capsules/c1/edit');
      await tester.enterText(field('Title'), 'Late edit');
      await tester.tap(find.widgetWithText(FilledButton, 'Save draft'));
      await tester.pumpAndSettle();
      expect(find.text("This capsule is already sealed and can't be changed."), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('Opening date picker starts today (any future moment, ADR-0017) and is saved with the Draft', (tester) async {
      await start(tester, '/capsules/c1/edit');
      await tester.tap(find.byKey(const Key('opening-date')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save draft'));
      await tester.pumpAndSettle();
      final now = DateTime.now();
      expect(drafts.saved.last.openingDate, DateTime(now.year, now.month, now.day));
    });

    testWidgets('Opening time: picked with the time picker, saved as HH:MM and named in the help line', (tester) async {
      drafts.stored = CapsuleDraft(id: 'c1', status: 'draft', openingDate: DateTime(2027, 3, 1));
      await start(tester, '/capsules/c1/edit');
      expect(find.text('Opens Monday 1 March 2027 at 00:00 in your Home Time Zone.'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('opening-time')));
      await tester.tap(find.byKey(const Key('opening-time')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save draft'));
      await tester.pumpAndSettle();
      expect(drafts.saved.last.openingTime, '09:00'); // the picker starts at 09:00 when no time is set
    });

    testWidgets('A saved Opening Time shows in the field and on the sealed card', (tester) async {
      drafts.stored = CapsuleDraft(id: 'c1', status: 'sealed', title: 'T', openingDate: DateTime(2027, 3, 1), openingTime: '09:37');
      await start(tester, '/capsules/c1/edit');
      expect(find.textContaining('It opens on 1 March 2027 at 09:37.'), findsOneWidget);
    });
  });

  group('Photos', () {
    PickedImage img(String name, String mime, [int size = 1000]) => PickedImage(name: name, bytes: Uint8List(size), mimeType: mime);

    Future<void> addPhotos(WidgetTester tester, List<PickedImage> files) async {
      pickedMany = files;
      await tester.ensureVisible(find.text('Add photos'));
      await tester.tap(find.text('Add photos'));
      await tester.pumpAndSettle();
    }

    testWidgets('Mixed selection: valid files upload, the others list their reasons', (tester) async {
      await start(tester, '/capsules/c1/edit');
      await addPhotos(tester, [
        img('a.jpg', 'image/jpeg'),
        img('b.jpg', 'image/jpeg'),
        img('c.jpg', 'image/jpeg'),
        img('big.png', 'image/png', 12 * 1024 * 1024),
        img('anim.gif', 'image/gif'),
      ]);
      expect(drafts.added, unorderedEquals(['a.jpg', 'b.jpg', 'c.jpg']));
      expect(find.text('big.png: Larger than 10 MB'), findsOneWidget);
      expect(find.text('anim.gif: Not JPG, PNG or WebP'), findsOneWidget);
    });

    testWidgets('Server rejects a file: that file shows its reason, the others continue', (tester) async {
      drafts.failNames['bad.jpg'] = const FileRejectedError(FileRejectReason.wrongType);
      await start(tester, '/capsules/c1/edit');
      await addPhotos(tester, [img('ok.jpg', 'image/jpeg'), img('bad.jpg', 'image/jpeg')]);
      expect(drafts.added, ['ok.jpg']);
      expect(find.text('bad.jpg: Not JPG, PNG or WebP'), findsOneWidget);
    });

    testWidgets('31st photo: Limit of 30 photos reached', (tester) async {
      drafts.stored = drafts.stored.copyWith(photos: [for (var i = 0; i < 29; i++) PhotoItem(id: 'p$i', url: 'u$i')]);
      await start(tester, '/capsules/c1/edit');
      await addPhotos(tester, [img('x.jpg', 'image/jpeg'), img('y.jpg', 'image/jpeg')]);
      expect(drafts.added, ['x.jpg']);
      expect(find.text('y.jpg: Limit of 30 photos reached'), findsOneWidget);
    });

    testWidgets('At most 3 uploads run at once', (tester) async {
      drafts.gate = Completer();
      await start(tester, '/capsules/c1/edit');
      pickedMany = [for (var i = 0; i < 5; i++) img('$i.jpg', 'image/jpeg')];
      await tester.tap(find.text('Add photos'));
      await tester.pump();
      expect(drafts.maxInFlight, 3);
      drafts.gate!.complete();
      await tester.pumpAndSettle();
      expect(drafts.added, hasLength(5));
      expect(drafts.maxInFlight, 3);
    });

    testWidgets('Captions and descriptions are saved with the Draft', (tester) async {
      drafts.stored = drafts.stored.copyWith(photos: const [PhotoItem(id: 'p1', url: 'u1')]);
      await start(tester, '/capsules/c1/edit');
      await tester.enterText(field('Caption'), 'Beach');
      await tester.enterText(field('Description'), 'Summer');
      await tester.tap(find.widgetWithText(FilledButton, 'Save draft'));
      await tester.pumpAndSettle();
      expect(drafts.photoTexts, ['p1|Beach|Summer']);
    });

    testWidgets('Tapping a photo in the grid edits that photo\'s caption', (tester) async {
      drafts.stored = drafts.stored.copyWith(photos: const [PhotoItem(id: 'p1', url: 'u1', caption: 'Beach'), PhotoItem(id: 'p2', url: 'u2', caption: 'Hill')]);
      await start(tester, '/capsules/c1/edit');
      expect(tester.widget<TextField>(field('Caption')).controller!.text, 'Beach');
      await tester.tap(find.bySemanticsLabel('Photo 2: Hill'));
      await tester.pump();
      expect(tester.widget<TextField>(field('Caption')).controller!.text, 'Hill');
      expect(tester.getSemantics(find.bySemanticsLabel('Photo 2: Hill')), isSemantics(isSelected: true, isButton: true));
    });
  });

  group('AI Message Assistant', () {
    Future<void> openAssistant(WidgetTester tester) async {
      await tester.tap(find.text('Write with AI'));
      await tester.pumpAndSettle();
    }

    Future<void> generate(WidgetTester tester, {String button = 'Generate message'}) async {
      await tester.tap(find.widgetWithText(FilledButton, button));
      await tester.pumpAndSettle();
    }

    testWidgets('Preview, Regenerate, Use this message; saving marks it AI-assisted', (tester) async {
      await start(tester, '/capsules/c1/edit');
      await openAssistant(tester);
      await tester.enterText(field('What do you want to say?'), 'Proud of you');
      await tester.tap(find.widgetWithText(ChoiceChip, 'Friendly'));
      await tester.enterText(field('Recipient (optional)'), 'Sam');
      await generate(tester);
      expect(find.textContaining('Suggestion 1'), findsOneWidget);
      expect(find.text('19 left today'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Regenerate'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Suggestion 2'), findsOneWidget);
      expect(ai.calls.first.description, 'Proud of you');
      expect(ai.calls.first.tone, Tone.friendly);
      expect(ai.calls.first.recipient, 'Sam');
      await tester.tap(find.widgetWithText(FilledButton, 'Use this message'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field('Message')).controller!.text, 'Suggestion 2');
      await tester.tap(find.widgetWithText(FilledButton, 'Save draft'));
      await tester.pumpAndSettle();
      expect(drafts.saved.last.aiAssisted, isTrue);
    });

    testWidgets('Generate then leave: the Message is unchanged', (tester) async {
      await start(tester, '/capsules/c1/edit');
      await openAssistant(tester);
      await tester.enterText(field('What do you want to say?'), 'Hi');
      await generate(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Write it myself'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field('Message')).controller!.text, 'Hello');
    });

    for (final (error, text) in [
      (const AiLimitReachedError(), 'Daily AI limit reached – it resets at midnight. You can still write your message yourself'),
      (const AiUnavailableError(), 'AI is unavailable right now'),
    ]) {
      testWidgets('Shows "$text" and keeps manual writing', (tester) async {
        ai.error = error;
        await start(tester, '/capsules/c1/edit');
        await openAssistant(tester);
        await tester.enterText(field('What do you want to say?'), 'Hi');
        await generate(tester);
        expect(find.text(text), findsOneWidget);
        expect(find.widgetWithText(TextButton, 'Write it myself'), findsOneWidget);
      });
    }
  });

  group('Editor restyle (#34)', () {
    testWidgets('Saving shows a "Saved." toast and keeps the inline status (C-24)', (tester) async {
      await start(tester, '/capsules/c1/edit');
      await tester.tap(find.widgetWithText(FilledButton, 'Save draft'));
      await tester.pumpAndSettle();
      expect(find.text('Saved.'), findsNWidgets(2)); // inline live region + toast
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('Recipient is chosen with radio buttons', (tester) async {
      await start(tester, '/capsules/c1/edit');
      expect(find.byType(RadioGroup<Object?>), findsNothing); // typed group below
      expect(find.byWidgetPredicate((w) => w is RadioListTile), findsNWidgets(3));
      await tester.tap(find.text('Someone else'));
      await tester.pumpAndSettle();
      expect(field('Recipient email'), findsOneWidget);
    });

    testWidgets('Labels sit above the fields and stay their accessible names', (tester) async {
      await start(tester, '/capsules/new');
      expect(find.text('Give your capsule a title'), findsOneWidget); // placeholder, not a floating label
      expect(find.bySemanticsLabel(RegExp(r'^Title')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Message')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Opening date')), findsOneWidget);
    });
  });
}
