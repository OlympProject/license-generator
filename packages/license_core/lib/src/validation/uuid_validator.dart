final RegExp _uuidPattern = RegExp(
  r'^[0-9a-fA-F]{8}-'
  r'[0-9a-fA-F]{4}-'
  r'[1-5][0-9a-fA-F]{3}-'
  r'[89abAB][0-9a-fA-F]{3}-'
  r'[0-9a-fA-F]{12}$',
);

bool isValidUuid(String input) {
  return _uuidPattern.hasMatch(input.trim());
}

