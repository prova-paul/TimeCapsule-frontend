/// At least 8 characters with a letter and a number; the API enforces the same rule.
bool isStrongPassword(String password) =>
    password.length >= 8 && RegExp(r'\p{L}', unicode: true).hasMatch(password) && RegExp(r'\d').hasMatch(password);
