import 'dart:io';

import '../config/config_loader.dart';

/// Updates the host Flutter app's pubspec.yaml to include the packages that the
/// generated code relies on (e.g. flutter_bloc, http, dio).
///
/// This keeps the generator opinionated but convenient: after `mango create`
/// the app should compile and run without manual pubspec edits in the common
/// case.
class PubspecUpdater {
  const PubspecUpdater._();

  static Future<void> ensureDependencies({
    required StateManagement stateManagement,
    required NetworkPackage networkPackage,
  }) async {
    final file = File('pubspec.yaml');
    if (!await file.exists()) {
      stdout.writeln(
        'Skipping pubspec.yaml update – no pubspec.yaml found in current directory.',
      );
      return;
    }

    final original = await file.readAsString();
    final updated = _injectDependencies(
      original,
      stateManagement: stateManagement,
      networkPackage: networkPackage,
    );

    if (updated == null || updated == original) {
      // Nothing to change.
      return;
    }

    await file.writeAsString(updated);
    stdout.writeln('Updated pubspec.yaml with required Mango dependencies.');
  }

  static String? _injectDependencies(
    String content, {
    required StateManagement stateManagement,
    required NetworkPackage networkPackage,
  }) {
    final lines = content.split('\n');
    final dependenciesIndex = lines.indexWhere(
      (line) => RegExp(r'^\s*dependencies:\s*$').hasMatch(line),
    );

    final requiredDeps = <String, String>{};

    // flutter_bloc for both cubit and bloc state management.
    if (stateManagement == StateManagement.cubit ||
        stateManagement == StateManagement.bloc) {
      requiredDeps['flutter_bloc'] = '^8.1.3';
    }

    // Network package.
    switch (networkPackage) {
      case NetworkPackage.http:
        requiredDeps['http'] = '^1.2.0';
        break;
      case NetworkPackage.dio:
        requiredDeps['dio'] = '^5.4.0';
        break;
    }

    if (requiredDeps.isEmpty) {
      return null;
    }

    if (dependenciesIndex == -1) {
      // No dependencies section at all – append one at the end.
      final buffer = StringBuffer()
        ..writeln(content.trimRight())
        ..writeln()
        ..writeln('dependencies:');

      for (final entry in requiredDeps.entries) {
        buffer.writeln('  ${entry.key}: ${entry.value}');
      }

      return buffer.toString();
    }

    final depsIndent =
        RegExp(r'^(\s*)').firstMatch(lines[dependenciesIndex])?.group(1) ?? '';
    final entryIndent = '$depsIndent  ';

    // Find the end of the dependencies block.
    var endIndex = lines.length;
    for (var i = dependenciesIndex + 1; i < lines.length; i++) {
      final line = lines[i];
      if (line.trim().isEmpty) {
        continue;
      }

      final indent =
          RegExp(r'^(\s*)').firstMatch(line)?.group(1)?.length ?? 0;
      final depsIndentLength = depsIndent.length;

      if (indent < depsIndentLength) {
        endIndex = i;
        break;
      }

      // Another top-level key (same indent) terminates the block.
      if (indent == depsIndentLength &&
          !line.trimLeft().startsWith('#') &&
          RegExp(r'^[a-zA-Z_]').hasMatch(line.trimLeft())) {
        endIndex = i;
        break;
      }
    }

    // Collect existing dependency names inside the block.
    final existingDeps = <String>{};
    for (var i = dependenciesIndex + 1; i < endIndex; i++) {
      final line = lines[i];
      final match =
          RegExp(r'^\s*([a-zA-Z_][\w\-]*):').firstMatch(line.trimRight());
      if (match != null) {
        existingDeps.add(match.group(1)!);
      }
    }

    final toInsert = <String>[];
    requiredDeps.forEach((name, version) {
      if (!existingDeps.contains(name)) {
        toInsert.add('$entryIndent$name: $version');
      }
    });

    if (toInsert.isEmpty) {
      return null;
    }

    final newLines = <String>[];
    newLines.addAll(lines.sublist(0, endIndex));
    newLines.addAll(toInsert);
    newLines.addAll(lines.sublist(endIndex));

    return newLines.join('\n');
  }
}


