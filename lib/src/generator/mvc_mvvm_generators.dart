import 'dart:io';

import 'package:path/path.dart' as p;

import '../config/config_loader.dart';
import '../utils/naming.dart';

/// Simple MVC-style feature generator.
///
/// Folder structure:
///   feature/
///     models/
///     views/
///     controllers/
class MvcFeatureGenerator {
  MvcFeatureGenerator({required this.config});

  final GeneratorConfig config;

  Future<void> generateFeature({
    required String featureName,
    List<String> entities = const <String>[],
    List<String> useCases = const <String>[],
  }) async {
    final featureSnake = Naming.snakeCase(featureName);
    final featurePascal = Naming.pascalCase(featureName);

    final featureRoot = Directory(p.join(config.featureRoot, featureSnake));
    final modelsDir = Directory(p.join(featureRoot.path, 'models'));
    final viewsDir = Directory(p.join(featureRoot.path, 'views'));
    final controllersDir = Directory(p.join(featureRoot.path, 'controllers'));

    await Future.wait([
      featureRoot.create(recursive: true),
      modelsDir.create(recursive: true),
      viewsDir.create(recursive: true),
      controllersDir.create(recursive: true),
    ]);

    // Models from entities.
    for (final rawName in entities) {
      final modelClass = Naming.pascalCase(rawName);
      final fileName = '${Naming.snakeCase(rawName)}_model.dart';
      final file = File(p.join(modelsDir.path, fileName));

      await _writeIfAbsent(file, '''
class $modelClass {
  // TODO: define fields for $modelClass
  const $modelClass();
}
''');
    }

    // Controller based on use cases.
    if (useCases.isNotEmpty) {
      final controllerClass = '${featurePascal}Controller';
      final controllerFile = File(p.join(
          controllersDir.path, '${Naming.snakeCase(controllerClass)}.dart'));

      final buffer = StringBuffer()
        ..writeln('class $controllerClass {')
        ..writeln('  const $controllerClass();')
        ..writeln();

      for (final rawUseCase in useCases) {
        final methodName = Naming.camelCase(rawUseCase);
        buffer
          ..writeln('  Future<void> $methodName() async {')
          ..writeln('    // TODO: implement $methodName logic')
          ..writeln('  }')
          ..writeln();
      }

      buffer.writeln('}');

      await _writeIfAbsent(controllerFile, '${buffer.toString()}\n');
    }

    // Basic example view.
    final viewFile = File(p.join(viewsDir.path, '${featureSnake}_view.dart'));

    await _writeIfAbsent(viewFile, '''
import 'package:flutter/material.dart';

class ${featurePascal}View extends StatelessWidget {
  const ${featurePascal}View({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('$featurePascal view'),
      ),
    );
  }
}
''');
  }

  Future<void> _writeIfAbsent(File file, String content) async {
    if (await file.exists()) {
      return;
    }

    await file.create(recursive: true);
    await file.writeAsString(content);
  }
}

/// Simple MVVM-style feature generator following common Flutter MVVM practices.
///
/// Folder structure (per feature):
///   feature/
///     models/       // data models backing the view
///     views/        // Widgets (HomeView, DetailsView, ...)
///     viewmodels/   // ChangeNotifier / state classes (HomeViewModel, ...)
class MvvmFeatureGenerator {
  MvvmFeatureGenerator({required this.config});

  final GeneratorConfig config;

  Future<void> generateFeature({
    required String featureName,
    List<String> entities = const <String>[],
    List<String> useCases = const <String>[],
  }) async {
    final featureSnake = Naming.snakeCase(featureName);
    final featurePascal = Naming.pascalCase(featureName);

    final featureRoot = Directory(p.join(config.featureRoot, featureSnake));
    final modelsDir = Directory(p.join(featureRoot.path, 'models'));
    final viewsDir = Directory(p.join(featureRoot.path, 'views'));
    final viewModelsDir = Directory(p.join(featureRoot.path, 'viewmodels'));

    await Future.wait([
      featureRoot.create(recursive: true),
      modelsDir.create(recursive: true),
      viewsDir.create(recursive: true),
      viewModelsDir.create(recursive: true),
    ]);

    // Models from entities.
    for (final rawName in entities) {
      final modelClass = Naming.pascalCase(rawName);
      final fileName = '${Naming.snakeCase(rawName)}_model.dart';
      final file = File(p.join(modelsDir.path, fileName));

      await _writeIfAbsent(file, '''
class $modelClass {
  // TODO: define fields for $modelClass
  const $modelClass();
}
''');
    }

    // ViewModel based on use cases.
    final viewModelClass = '${featurePascal}ViewModel';
    final viewModelFile = File(
      p.join(viewModelsDir.path, '${Naming.snakeCase(viewModelClass)}.dart'),
    );

    final buffer = StringBuffer()
      ..writeln("import 'package:flutter/foundation.dart';")
      ..writeln()
      ..writeln('class $viewModelClass extends ChangeNotifier {')
      ..writeln('  $viewModelClass();')
      ..writeln();

    for (final rawUseCase in useCases) {
      final methodName = Naming.camelCase(rawUseCase);
      buffer
        ..writeln('  Future<void> $methodName() async {')
        ..writeln(
            '    // TODO: implement $methodName and call notifyListeners() as needed')
        ..writeln('  }')
        ..writeln();
    }

    buffer.writeln('}');

    await _writeIfAbsent(viewModelFile, '${buffer.toString()}\n');

    // Basic example view.
    final viewFile = File(p.join(viewsDir.path, '${featureSnake}_view.dart'));

    await _writeIfAbsent(viewFile, '''
import 'package:flutter/material.dart';

class ${featurePascal}View extends StatelessWidget {
  const ${featurePascal}View({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('$featurePascal view'),
      ),
    );
  }
}
''');
  }

  Future<void> _writeIfAbsent(File file, String content) async {
    if (await file.exists()) {
      return;
    }

    await file.create(recursive: true);
    await file.writeAsString(content);
  }
}
