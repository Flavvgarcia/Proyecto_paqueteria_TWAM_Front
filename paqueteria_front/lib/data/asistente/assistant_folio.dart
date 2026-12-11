final RegExp _folioPattern = RegExp(
  r'(?<![A-Za-z0-9_])[A-Fa-f0-9]{8}(?![A-Za-z0-9_])',
);

String? extractAssistantFolio(String text) {
  for (final match in _folioPattern.allMatches(text)) {
    final folio = match.group(0)!;
    if (RegExp(r'[0-9]').hasMatch(folio)) return folio.toUpperCase();
  }
  return null;
}
