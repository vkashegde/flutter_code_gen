/// String/naming helpers used when generating files.
class Naming {
  const Naming._();

  static String _normalize(String input) {
    return input.trim().replaceAll(RegExp(r'[\s\-]+'), '_');
  }

  /// Convert arbitrary input into `snake_case`.
  static String snakeCase(String input) {
    input = _normalize(input);
    if (input.isEmpty) return input;

    final buffer = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final char = input[i];
      final isUpper = char.toUpperCase() == char && char.toLowerCase() != char;

      if (isUpper && i > 0 && input[i - 1] != '_' && !isDigit(input[i - 1])) {
        buffer.write('_');
      }
      buffer.write(char.toLowerCase());
    }

    return buffer.toString();
  }

  /// Convert arbitrary input into `PascalCase`.
  static String pascalCase(String input) {
    input = _normalize(input);
    if (input.isEmpty) return input;

    final parts = input.split(RegExp(r'[_\s]+'));
    return parts
        .where((p) => p.isNotEmpty)
        .map((p) => p[0].toUpperCase() + p.substring(1).toLowerCase())
        .join();
  }

  /// Convert arbitrary input into `camelCase`.
  static String camelCase(String input) {
    final pascal = pascalCase(input);
    if (pascal.isEmpty) return pascal;
    return pascal[0].toLowerCase() + pascal.substring(1);
  }

  static bool isDigit(String char) => RegExp(r'\d').hasMatch(char);
}
