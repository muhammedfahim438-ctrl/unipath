/// Shared, product-wide input rules for UniPath.
///
/// Student and admin accounts both use email identities, so they must agree on
/// what a valid address is. Keeping the regex in one place prevents one screen
/// from rejecting an address that another screen accepts.
bool isValidEmail(String value) {
  final email = value.trim();
  if (email.isEmpty) return false;
  return RegExp(r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$')
      .hasMatch(email);
}

/// Allows the names students actually have: spaces, hyphens, apostrophes and
/// periods, while still blocking digits and punctuation-only input.
bool isValidPersonName(String value) {
  final name = value.trim();
  if (name.length < 3 || name.length > 60) return false;
  return RegExp(r"^[A-Za-z][A-Za-z\s'’.\-]+$").hasMatch(name);
}
