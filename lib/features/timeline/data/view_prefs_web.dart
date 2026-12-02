import 'package:web/web.dart' as web;

Future<void> init() async {}

String? getItem(String key) => web.window.localStorage.getItem(key);
void setItem(String key, String value) => web.window.localStorage.setItem(key, value);
