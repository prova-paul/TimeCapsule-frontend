// Non-web builds (tests) keep nothing; tests override the store anyway.
String? getItem(String key) => null;
void setItem(String key, String value) {}
