import 'dart:io';

import 'package:path/path.dart' as p;

import '../config/config_loader.dart';
import '../utils/naming.dart';

/// Generates a single feature with Data/Domain/Presentation layers and tests.
class FeatureGenerator {
  FeatureGenerator({required this.config});

  final GeneratorConfig config;

  Future<void> generateFeature({
    required String featureName,
    List<String> entities = const <String>[],
    List<String> useCases = const <String>[],
  }) async {
    final featureSnake = Naming.snakeCase(featureName);
    final featurePascal = Naming.pascalCase(featureName);

    final featureRoot = Directory(p.join(config.featureRoot, featureSnake));
    final dataDir = Directory(p.join(featureRoot.path, 'data'));
    final domainDir = Directory(p.join(featureRoot.path, 'domain'));
    final presentationDir = Directory(p.join(featureRoot.path, 'presentation'));

    // Create base directories.
    await Future.wait([
      featureRoot.create(recursive: true),
      dataDir.create(recursive: true),
      domainDir.create(recursive: true),
      presentationDir.create(recursive: true),
    ]);

    await _generateDomainLayer(
      domainDir: domainDir,
      featurePascal: featurePascal,
      entities: entities,
      useCases: useCases,
    );

    await _generateDataLayer(
      dataDir: dataDir,
      featurePascal: featurePascal,
      entities: entities,
      useCases: useCases,
    );

    await _generatePresentationLayer(
      presentationDir: presentationDir,
      featurePascal: featurePascal,
      useCases: useCases,
    );

    await _generateTests(
      featureSnake: featureSnake,
      featurePascal: featurePascal,
      useCases: useCases,
    );
  }

  Future<void> _generateDomainLayer({
    required Directory domainDir,
    required String featurePascal,
    required List<String> entities,
    required List<String> useCases,
  }) async {
    final entitiesDir = Directory(p.join(domainDir.path, 'entities'));
    final repositoriesDir = Directory(p.join(domainDir.path, 'repositories'));
    final usecasesDir = Directory(p.join(domainDir.path, 'usecases'));

    await Future.wait([
      entitiesDir.create(recursive: true),
      repositoriesDir.create(recursive: true),
      usecasesDir.create(recursive: true),
    ]);

    // Entities.
    for (final rawName in entities) {
      final entityClass = Naming.pascalCase(rawName);
      final entityFileName = '${Naming.snakeCase(rawName)}.dart';
      final file = File(p.join(entitiesDir.path, entityFileName));

      await _writeIfAbsent(file, '''
class $entityClass {
  // TODO: define fields for $entityClass
  const $entityClass();
}
''');
    }

    // Repository interface.
    final repositoryName = '${featurePascal}Repository';
    final repositoryFile = File(
      p.join(repositoriesDir.path, '${Naming.snakeCase(repositoryName)}.dart'),
    );

    final buffer = StringBuffer()..writeln('abstract class $repositoryName {');

    if (useCases.isEmpty) {
      buffer.writeln('  // TODO: define contracts for $repositoryName');
    } else {
      for (final rawUseCase in useCases) {
        final methodName = Naming.camelCase(rawUseCase);
        buffer.writeln(
          '  Future<void> $methodName(); // TODO: define proper params/return type',
        );
      }
    }

    buffer.writeln('}');

    await _writeIfAbsent(repositoryFile, '${buffer.toString()}\n');

    // Use cases.
    for (final rawUseCase in useCases) {
      final useCaseClass = Naming.pascalCase(rawUseCase);
      final useCaseFileName = '${Naming.snakeCase(rawUseCase)}.dart';
      final file = File(p.join(usecasesDir.path, useCaseFileName));

      final methodName = Naming.camelCase(rawUseCase);

      await _writeIfAbsent(file, '''
import '../repositories/${Naming.snakeCase(repositoryName)}.dart';

class $useCaseClass {
  const $useCaseClass(this._repository);

  final $repositoryName _repository;

  Future<void> call() {
    // TODO: define parameters and return type
    return _repository.$methodName();
  }
}
''');
    }
  }

  Future<void> _generateDataLayer({
    required Directory dataDir,
    required String featurePascal,
    required List<String> entities,
    required List<String> useCases,
  }) async {
    final modelsDir = Directory(p.join(dataDir.path, 'models'));
    final repositoriesDir = Directory(p.join(dataDir.path, 'repositories'));

    await Future.wait([
      modelsDir.create(recursive: true),
      repositoriesDir.create(recursive: true),
    ]);

    // DTOs + mappers.
    for (final rawName in entities) {
      final entityClass = Naming.pascalCase(rawName);
      final dtoClass = '${entityClass}Dto';
      final dtoFileName = '${Naming.snakeCase(rawName)}_dto.dart';
      final file = File(p.join(modelsDir.path, dtoFileName));

      await _writeIfAbsent(file, '''
/// Data transfer object for [$entityClass].
class $dtoClass {
  // TODO: define fields mirroring $entityClass
  const $dtoClass();

  Map<String, dynamic> toJson() {
    // TODO: implement serialization
    return <String, dynamic>{};
  }

  static $dtoClass fromJson(Map<String, dynamic> json) {
    // TODO: implement deserialization
    return const $dtoClass();
  }

  // TODO: add mapping to/from domain entity if desired.
}
''');
    }

    // Repository implementation.
    final repositoryName = '${featurePascal}Repository';
    final repositoryImplName = '${repositoryName}Impl';
    final repositoryFileName = '${Naming.snakeCase(repositoryImplName)}.dart';
    final domainRepositoryImport =
        '../domain/repositories/${Naming.snakeCase(repositoryName)}.dart';

    final file = File(p.join(repositoriesDir.path, repositoryFileName));

    final buffer = StringBuffer()
      ..writeln("import '$domainRepositoryImport';")
      ..writeln()
      ..writeln('class $repositoryImplName implements $repositoryName {');

    if (useCases.isEmpty) {
      buffer.writeln('  const $repositoryImplName();');
      buffer.writeln();
      buffer.writeln(
        '  // TODO: implement $repositoryName methods using data sources (e.g. Supabase, REST, etc.).',
      );
    } else {
      buffer.writeln('  const $repositoryImplName();');
      buffer.writeln();
      for (final rawUseCase in useCases) {
        final methodName = Naming.camelCase(rawUseCase);
        buffer
          ..writeln('  @override')
          ..writeln('  Future<void> $methodName() async {')
          ..writeln(
            '    // TODO: implement $methodName using your data sources',
          )
          ..writeln('    throw UnimplementedError();')
          ..writeln('  }')
          ..writeln();
      }
    }

    buffer.writeln('}');

    await _writeIfAbsent(file, '${buffer.toString()}\n');
  }

  Future<void> _generatePresentationLayer({
    required Directory presentationDir,
    required String featurePascal,
    required List<String> useCases,
  }) async {
    switch (config.stateManagement) {
      case StateManagement.cubit:
        await _generateCubitPresentation(
          presentationDir: presentationDir,
          featurePascal: featurePascal,
          useCases: useCases,
        );
        break;
      case StateManagement.bloc:
        // For now we treat bloc similarly to cubit in terms of skeleton;
        // you can extend this later with events & states.
        await _generateCubitPresentation(
          presentationDir: presentationDir,
          featurePascal: featurePascal,
          useCases: useCases,
        );
        break;
    }
  }

  Future<void> _generateCubitPresentation({
    required Directory presentationDir,
    required String featurePascal,
    required List<String> useCases,
  }) async {
    final cubitDir = Directory(p.join(presentationDir.path, 'cubit'));
    await cubitDir.create(recursive: true);

    final featureSnake = Naming.snakeCase(featurePascal);
    final stateFile = File(p.join(cubitDir.path, '${featureSnake}_state.dart'));
    final cubitFile = File(p.join(cubitDir.path, '${featureSnake}_cubit.dart'));

    final stateClass = '${featurePascal}State';
    final cubitClass = '${featurePascal}Cubit';

    await _writeIfAbsent(stateFile, '''
enum ${featurePascal}Status { initial, loading, success, failure }

class $stateClass {
  const $stateClass({
    this.status = ${featurePascal}Status.initial,
    this.errorMessage,
  });

  final ${featurePascal}Status status;
  final String? errorMessage;

  $stateClass copyWith({
    ${featurePascal}Status? status,
    String? errorMessage,
  }) {
    return $stateClass(
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}
''');

    final buffer = StringBuffer()
      ..writeln("import 'package:flutter_bloc/flutter_bloc.dart';")
      ..writeln("import '${featureSnake}_state.dart';")
      ..writeln()
      ..writeln('class $cubitClass extends Cubit<$stateClass> {')
      ..writeln('  $cubitClass() : super(const $stateClass());')
      ..writeln()
      ..writeln('  // TODO: inject use cases via constructor')
      ..writeln();

    for (final rawUseCase in useCases) {
      final methodName = Naming.camelCase(rawUseCase);
      buffer
        ..writeln('  Future<void> $methodName() async {')
        ..writeln(
          '    emit(state.copyWith(status: ${featurePascal}Status.loading));',
        )
        ..writeln('    try {')
        ..writeln('      // TODO: call $rawUseCase use case')
        ..writeln(
          '      emit(state.copyWith(status: ${featurePascal}Status.success));',
        )
        ..writeln('    } catch (e) {')
        ..writeln(
          '      emit(state.copyWith(status: ${featurePascal}Status.failure, errorMessage: e.toString()));',
        )
        ..writeln('    }')
        ..writeln('  }')
        ..writeln();
    }

    buffer.writeln('}');

    await _writeIfAbsent(cubitFile, '${buffer.toString()}\n');
  }

  Future<void> _generateTests({
    required String featureSnake,
    required String featurePascal,
    required List<String> useCases,
  }) async {
    final root = Directory(p.join(config.testRoot, featureSnake));
    final domainDir = Directory(p.join(root.path, 'domain', 'usecases'));
    final presentationDir = Directory(
      p.join(root.path, 'presentation', 'cubit'),
    );

    await Future.wait([
      domainDir.create(recursive: true),
      presentationDir.create(recursive: true),
    ]);

    for (final rawUseCase in useCases) {
      final useCaseClass = Naming.pascalCase(rawUseCase);
      final testFileName = '${Naming.snakeCase(rawUseCase)}_test.dart';

      final file = File(p.join(domainDir.path, testFileName));

      await _writeIfAbsent(file, '''
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('$useCaseClass', () {
    test('TODO: describe behavior', () {
      // TODO: write tests for $useCaseClass use case.
    });
  });
}
''');
    }

    // Cubit test skeleton.
    final cubitTestFile = File(
      p.join(presentationDir.path, '${featureSnake}_cubit_test.dart'),
    );

    await _writeIfAbsent(cubitTestFile, '''
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('${featurePascal}Cubit', () {
    test('initial state', () {
      // TODO: verify initial state of ${featurePascal}Cubit.
    });
  });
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
