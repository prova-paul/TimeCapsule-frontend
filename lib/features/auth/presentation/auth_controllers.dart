import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/session.dart';
import '../../../core/time/browser_time_zone.dart';
import '../providers.dart';

/// One action per screen; state is the action's progress (O-4 notifier style).
class SignUpController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> submit({required String fullName, required String email, required String password}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(authRepositoryProvider).signUp(
          fullName: fullName,
          email: email,
          password: password,
          timeZone: ref.read(browserTimeZoneProvider),
        ));
    return !state.hasError;
  }
}

class LoginController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> submit(String email, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      ref.read(sessionProvider.notifier).signIn(await ref.read(authRepositoryProvider).login(email, password));
    });
  }
}

class VerifyController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncLoading();

  Future<void> verify(String token) async => state = await AsyncValue.guard(() => ref.read(authRepositoryProvider).verify(token));
}

/// Shared shape for one-shot form actions: state is the action's progress.
class ActionController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> run(Future<void> Function(Ref ref) action) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => action(ref));
    return !state.hasError;
  }
}

final forgotControllerProvider = NotifierProvider.autoDispose<ActionController, AsyncValue<void>>(ActionController.new);
final resetControllerProvider = NotifierProvider.autoDispose<ActionController, AsyncValue<void>>(ActionController.new);

final signUpControllerProvider = NotifierProvider.autoDispose<SignUpController, AsyncValue<void>>(SignUpController.new);
final loginControllerProvider = NotifierProvider.autoDispose<LoginController, AsyncValue<void>>(LoginController.new);
final verifyControllerProvider = NotifierProvider.autoDispose<VerifyController, AsyncValue<void>>(VerifyController.new);
