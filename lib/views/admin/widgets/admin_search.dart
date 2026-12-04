bool adminSearchMatches(String query, Iterable<String> fields) {
  final normalizedQuery = query.trim().toLowerCase();
  return normalizedQuery.isEmpty ||
      fields.any((field) => field.toLowerCase().contains(normalizedQuery));
}
