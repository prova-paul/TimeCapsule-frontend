import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/session.dart';
import '../../../core/files/image_picker.dart';
import '../../../core/time/browser_time_zone.dart';
import '../domain/profile_repository.dart';
import '../providers.dart';

class ProfileController extends AsyncNotifier<Profile> {
  @override
  Future<Profile> build() => ref.read(profileRepositoryProvider).fetch();

  Future<Object?> uploadAvatar(PickedImage image) async {
    try {
      state = AsyncData(await ref.read(profileRepositoryProvider).uploadAvatar(image));
      return null;
    } catch (e) {
      return e;
    }
  }

  /// Returns the error, or null when saved.
  Future<Object?> save({String? fullName, bool? remindersEnabled, String? homeTimeZone}) async {
    try {
      state = AsyncData(await ref.read(profileRepositoryProvider).update(
            fullName: fullName,
            remindersEnabled: remindersEnabled,
            homeTimeZone: homeTimeZone,
          ));
      return null;
    } catch (e) {
      return e;
    }
  }
}

final profileControllerProvider = AsyncNotifierProvider<ProfileController, Profile>(ProfileController.new);

class ChangePasswordController extends Notifier<AsyncValue<void>?> {
  @override
  AsyncValue<void>? build() => null;

  Future<void> submit(String current, String next) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      ref.read(sessionProvider.notifier).signIn(await ref.read(profileRepositoryProvider).changePassword(current, next));
    });
  }
}

final changePasswordControllerProvider = NotifierProvider.autoDispose<ChangePasswordController, AsyncValue<void>?>(ChangePasswordController.new);

/// The device zone to suggest when it differs from the Home Time Zone; null when nothing to ask.
class TimeZonePromptController extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {
    // Signed-in state only: token refreshes must not re-ask after "Not now".
    if (!ref.watch(sessionProvider.select((s) => s.value != null))) return null;
    final device = ref.read(browserTimeZoneProvider);
    final profile = await ref.read(profileRepositoryProvider).fetch();
    return profile.homeTimeZone == device ? null : device;
  }

  void dismiss() => state = const AsyncData(null);

  /// Only Capsules sealed afterwards use the new zone.
  Future<void> accept(String zone) async {
    await ref.read(profileControllerProvider.notifier).save(homeTimeZone: zone);
    state = const AsyncData(null);
  }
}

final timeZonePromptProvider = AsyncNotifierProvider<TimeZonePromptController, String?>(TimeZonePromptController.new);
