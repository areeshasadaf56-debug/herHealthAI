final _email = RegExp(r'^[^\s@]+@[^\s@.]+(\.[^\s@.]+)+$');

/// Shape check only (name@domain.tld, no spaces), the same rule the
/// server uses. Whether the mailbox exists is proved by the emailed code.
bool isValidEmail(String email) =>
    email.length <= 254 && _email.hasMatch(email);
