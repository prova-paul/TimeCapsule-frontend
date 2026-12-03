import 'package:shared_preferences/shared_preferences.dart';

SharedPreferencesWithCache? _prefs;

/// Loads the two keys once at app start (`main`), so reads stay synchronous like `localStorage`.
Future<void> init() async {
  try {
    _prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(allowList: {'tc.timeline.view', 'tc.timeline.sort', 'tc.unlock.seen'}),
    );
  } catch (_) {
    // No plugin (tests): nothing is kept, as before.
  }
}

String? getItem(String key) => _prefs?.getString(key);
void setItem(String key, String value) => _prefs?.setString(key, value);
