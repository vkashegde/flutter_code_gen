import 'dart:io';

import 'package:args/args.dart';

import '../config/config_loader.dart';
import '../generator/feature_generator.dart';
import '../generator/mvc_mvvm_generators.dart';
import '../generator/core_scaffolder.dart';
import '../generator/example_feature_wiring.dart';
import '../generator/main_scaffolder.dart';
import '../utils/pubspec_updater.dart';

/// Minimal exit code helper to avoid extra dependencies.
class ExitCode {
  const ExitCode._(this.code);

  /// Successful execution.
  static const ExitCode success = ExitCode._(0);

  /// Command line usage error.
  static const ExitCode usage = ExitCode._(64);

  final int code;
}

/// Entry point used by `bin/flutter_code_gen.dart`.
Future<int> runCli(List<String> arguments) async {
  final parser = ArgParser()
    ..addFlag(
      'help',
      abbr: 'h',
      negatable: false,
      help: 'Print this usage information.',
    )
    ..addOption(
      'config',
      abbr: 'c',
      defaultsTo: 'clean_arch.yaml',
      help: 'Path to the generator YAML config file.',
    );

  // `init` command - simple non-interactive bootstrap (legacy).
  final initCommand = ArgParser()
    ..addFlag(
      'overwrite',
      abbr: 'o',
      negatable: false,
      help: 'Overwrite existing config if it already exists.',
    );

  // `create` command - interactive project setup.
  final createCommand = ArgParser()
    ..addOption(
      'project_name',
      abbr: 'n',
      help: 'Name of the project (used for display only).',
    )
    ..addOption(
      'architecture',
      abbr: 'a',
      allowed: ['mvc', 'mvvm', 'clean'],
      help: 'Architecture to use. If omitted, you will be prompted (MVC / MVVM / Clean).',
    )
    ..addOption(
      'state-management',
      abbr: 's',
      allowed: ['cubit', 'bloc'],
      help: 'State management to use. If omitted, you will be prompted (Cubit / Bloc).',
    )
    ..addOption(
      'network-package',
      abbr: 'p',
      allowed: ['http', 'dio'],
      help: 'Network package to scaffold. If omitted, you will be prompted (http / dio).',
    );

  // `feature` command (legacy explicit feature generation).
  final featureCommand = ArgParser()
    ..addOption(
      'entities',
      abbr: 'e',
      help: 'Comma-separated list of entity names. Example: User,Token',
    )
    ..addOption(
      'usecases',
      abbr: 'u',
      help: 'Comma-separated list of use case names. Example: Login,Register',
    )
    ..addOption(
      'state-management',
      abbr: 's',
      allowed: ['cubit', 'bloc'],
      help: 'Override state management just for this feature.',
    );

  // `add` command - preferred way to add a feature.
  final addCommand = ArgParser()
    ..addOption(
      'feature_name',
      abbr: 'f',
      help: 'Name of the feature to add. Example: Home,Payments,Insights',
    )
    ..addOption(
      'entities',
      abbr: 'e',
      help: 'Comma-separated list of entity names. Example: User,Token',
    )
    ..addOption(
      'usecases',
      abbr: 'u',
      help: 'Comma-separated list of use case names. Example: Login,Register',
    )
    ..addOption(
      'state-management',
      abbr: 's',
      allowed: ['cubit', 'bloc'],
      help: 'Override state management just for this feature.',
    );

  parser
    ..addCommand('init', initCommand)
    ..addCommand('create', createCommand)
    ..addCommand('feature', featureCommand)
    ..addCommand('add', addCommand);

  ArgResults argResults;
  try {
    argResults = parser.parse(arguments);
  } on FormatException catch (e) {
    _printError(e.message);
    _printUsage(parser);
    return ExitCode.usage.code;
  }

  if (argResults['help'] == true || argResults.command == null) {
    _printUsage(parser);
    return ExitCode.success.code;
  }

  final configPath = argResults['config'] as String;
  final command = argResults.command!;

  switch (command.name) {
    case 'init':
      return _handleInit(command, configPath);
    case 'create':
      return _handleCreate(command, configPath);
    case 'feature':
      return _handleFeature(command, configPath);
    case 'add':
      return _handleAdd(command, configPath);
    default:
      _printError('Unknown command: ${command.name}');
      _printUsage(parser);
      return ExitCode.usage.code;
  }
}

int _handleInit(ArgResults command, String configPath) {
  final overwrite = command['overwrite'] as bool;
  final configFile = File(configPath);

  if (configFile.existsSync() && !overwrite) {
    stdout.writeln(
      'Config "$configPath" already exists. '
      'Use --overwrite to regenerate it.',
    );
    return ExitCode.success.code;
  }

  final defaultConfig = GeneratorConfig.defaultConfig();
  ConfigLoader.writeConfigSync(configPath, defaultConfig);

  // Basic folder skeleton for clean architecture.
  for (final dir in [
    Directory('lib'),
    Directory('lib/core'),
    Directory('lib/features'),
    Directory('test/features'),
  ]) {
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
  }

  stdout.writeln('Created clean-architecture config at "$configPath".');
  stdout.writeln('Base structure prepared under lib/ and test/.');
  return ExitCode.success.code;
}

Future<int> _handleCreate(ArgResults command, String configPath) async {
  final projectName = command['project_name'] as String?;

  // If we're not inside a Flutter project yet (no pubspec.yaml), create one
  // so the user can simply run `mango create` in an empty directory.
  final pubspecFile = File('pubspec.yaml');
  if (!await pubspecFile.exists()) {
    if (projectName == null || projectName.trim().isEmpty) {
      _printError(
        'No pubspec.yaml found in the current directory.\n'
        'Either run "mango create" inside an existing Flutter project, '
        'or provide --project_name so a new Flutter app can be created for you.',
      );
      return ExitCode.usage.code;
    }

    stdout.writeln(
      'No pubspec.yaml found. Creating a new Flutter project "$projectName"...',
    );

    // Allow overriding the flutter binary via env for environments where the
    // "flutter" shim is not directly visible to Process.run (e.g. PowerShell
    // function aliases). Fallback to just "flutter".
    final flutterBinary = Platform.environment['MANGO_FLUTTER_BIN'] ?? 'flutter';

    ProcessResult createResult;
    try {
      createResult = await Process.run(
        flutterBinary,
        <String>[
          'create',
          '--platforms=android,ios,web',
          projectName,
        ],
      );
    } on ProcessException catch (e) {
      _printError(
        'Failed to execute "$flutterBinary create". Make sure Flutter is installed '
        'and available on your PATH in this shell, or set the MANGO_FLUTTER_BIN '
        'environment variable to the full path of your flutter executable.\n'
        'Details: $e',
      );
      return ExitCode.usage.code;
    }

    if (createResult.stdout is String && (createResult.stdout as String).isNotEmpty) {
      stdout.write(createResult.stdout);
    }
    if (createResult.stderr is String && (createResult.stderr as String).isNotEmpty) {
      stderr.write(createResult.stderr);
    }

    if (createResult.exitCode != 0) {
      _printError(
        'Failed to create Flutter project "$projectName" '
        '(exit code ${createResult.exitCode}).',
      );
      return createResult.exitCode;
    }

    // Change the working directory so the rest of the generator logic operates
    // inside the newly created Flutter project.
    Directory.current = Directory(projectName);
    stdout.writeln('Entering project directory "$projectName".');
  }

  // Ask for architecture if not provided.
  var architectureValue = command['architecture'] as String?;
  if (architectureValue == null || architectureValue.isEmpty) {
    stdout.writeln('Select architecture:');
    stdout.writeln('  1) MVC');
    stdout.writeln('  2) MVVM');
    stdout.writeln('  3) Clean Architecture');
    stdout.write('Enter choice [1-3]: ');
    final choice = stdin.readLineSync()?.trim();
    switch (choice) {
      case '1':
        architectureValue = 'mvc';
        break;
      case '2':
        architectureValue = 'mvvm';
        break;
      case '3':
      default:
        architectureValue = 'clean';
        break;
    }
  }

  // Ask for state management if not provided.
  var stateManagementValue = command['state-management'] as String?;
  if (stateManagementValue == null || stateManagementValue.isEmpty) {
    stdout.writeln('Select state management:');
    stdout.writeln('  1) Cubit (flutter_bloc)');
    stdout.writeln('  2) Bloc (flutter_bloc)');
    stdout.write('Enter choice [1-2]: ');
    final choice = stdin.readLineSync()?.trim();
    switch (choice) {
      case '2':
        stateManagementValue = 'bloc';
        break;
      case '1':
      default:
        stateManagementValue = 'cubit';
        break;
    }
  }

  // Ask for network package if not provided.
  var networkPackageValue = command['network-package'] as String?;
  if (networkPackageValue == null || networkPackageValue.isEmpty) {
    stdout.writeln('Select network package:');
    stdout.writeln('  1) http');
    stdout.writeln('  2) dio');
    stdout.write('Enter choice [1-2]: ');
    final choice = stdin.readLineSync()?.trim();
    switch (choice) {
      case '2':
        networkPackageValue = 'dio';
        break;
      case '1':
      default:
        networkPackageValue = 'http';
        break;
    }
  }

  final config = GeneratorConfig.defaultConfig()
    ..architecture = Architecture.fromString(architectureValue)
    ..stateManagement = StateManagement.fromString(stateManagementValue)
    ..networkPackage = NetworkPackage.fromString(networkPackageValue);

  ConfigLoader.writeConfigSync(configPath, config);

  // Base folder skeleton common to all architectures.
  for (final dir in [
    Directory('lib'),
    Directory('lib/core'),
    Directory(config.featureRoot),
    Directory(config.testRoot),
  ]) {
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
  }

  // Generate shared core scaffolding (constants, network, utils).
  await CoreScaffolder.generateCore(config);

  // Generate an example feature for reference.
  const exampleFeatureName = 'example_feature';
  final exampleEntities = <String>['ExampleItem'];
  final exampleUseCases = <String>['LoadExample'];

  switch (config.architecture) {
    case Architecture.clean:
      final generator = FeatureGenerator(config: config);
      await generator.generateFeature(
        featureName: exampleFeatureName,
        entities: exampleEntities,
        useCases: exampleUseCases,
      );
      break;
    case Architecture.mvc:
      final generator = MvcFeatureGenerator(config: config);
      await generator.generateFeature(
        featureName: exampleFeatureName,
        entities: exampleEntities,
        useCases: exampleUseCases,
      );
      break;
    case Architecture.mvvm:
      final generator = MvvmFeatureGenerator(config: config);
      await generator.generateFeature(
        featureName: exampleFeatureName,
        entities: exampleEntities,
        useCases: exampleUseCases,
      );
      break;
  }

  // Add real network + UI wiring to the clean-architecture example feature so
  // that the app works end-to-end out of the box.
  if (config.architecture == Architecture.clean) {
    await ExampleFeatureWiring.apply(config: config);
  }

  // Generate a minimal main.dart that wires the example feature with the
  // necessary MultiBlocProvider and dependencies.
  await MainScaffolder.generateMain(config);

  // Ensure required dependencies are present in the host app's pubspec.yaml.
  await PubspecUpdater.ensureDependencies(
    stateManagement: config.stateManagement,
    networkPackage: config.networkPackage,
  );

  // Try to run `flutter pub get` so the user can immediately run the app.
  await _runFlutterPubGet();

  stdout.writeln(
    'Project${projectName == null ? '' : ' "$projectName"'} initialized '
    'with architecture "${config.architecture.asConfigValue}" and '
    'state management "${config.stateManagement.asConfigValue}".',
  );
  stdout.writeln(
    'An "example_feature" was generated for reference; you can delete it later.',
  );

  return ExitCode.success.code;
}

Future<int> _handleFeature(ArgResults command, String configPath) async {
  final rest = command.rest;
  if (rest.isEmpty) {
    _printError(
      'Missing feature name.\nExample: feature auth -e User,Token -u Login,Register',
    );
    return ExitCode.usage.code;
  }

  final featureName = rest.first;
  return _generateFeatureForCommand(
    command: command,
    configPath: configPath,
    featureName: featureName,
  );
}

Future<int> _handleAdd(ArgResults command, String configPath) async {
  final cliName = command['feature_name'] as String?;
  final featureName = cliName ?? (command.rest.isNotEmpty ? command.rest.first : null);

  if (featureName == null || featureName.trim().isEmpty) {
    _printError(
      'Missing feature name.\nExample: add --feature_name Home -e User -u LoadHome',
    );
    return ExitCode.usage.code;
  }

  return _generateFeatureForCommand(
    command: command,
    configPath: configPath,
    featureName: featureName,
  );
}

Future<int> _generateFeatureForCommand({
  required ArgResults command,
  required String configPath,
  required String featureName,
}) async {
  final entities = _splitListOption(command['entities'] as String?);
  final useCases = _splitListOption(command['usecases'] as String?);
  final overrideStateManagement = command['state-management'] as String?;

  final config = await ConfigLoader.load(configPath);
  if (overrideStateManagement != null && overrideStateManagement.isNotEmpty) {
    config.stateManagement = StateManagement.fromString(
      overrideStateManagement,
    );
  }

  switch (config.architecture) {
    case Architecture.clean:
      final generator = FeatureGenerator(config: config);
      await generator.generateFeature(
        featureName: featureName,
        entities: entities,
        useCases: useCases,
      );
      break;
    case Architecture.mvc:
      final generator = MvcFeatureGenerator(config: config);
      await generator.generateFeature(
        featureName: featureName,
        entities: entities,
        useCases: useCases,
      );
      break;
    case Architecture.mvvm:
      final generator = MvvmFeatureGenerator(config: config);
      await generator.generateFeature(
        featureName: featureName,
        entities: entities,
        useCases: useCases,
      );
      break;
  }

  stdout.writeln('Feature "$featureName" generated successfully.');
  return ExitCode.success.code;
}

List<String> _splitListOption(String? value) {
  if (value == null || value.trim().isEmpty) {
    return <String>[];
  }

  return value.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
}

void _printUsage(ArgParser parser) {
  stdout.writeln('''
Mango – Auto Architecture & Feature Generator

Usage:
  mango init [-c clean_arch.yaml] [--overwrite]
  mango create --project_name my_app
  mango feature <feature_name> \\
    [-c clean_arch.yaml] \\
    [-e User,Token] \\
    [-u Login,Register] \\
    [-s cubit|bloc]
  mango add --feature_name Home \\
    [-c clean_arch.yaml] \\
    [-e User,Token] \\
    [-u LoadHome] \\
    [-s cubit|bloc]

Global options:
${parser.usage}
''');
}

void _printError(String message) {
  stderr.writeln('Error: $message');
}

Future<void> _runFlutterPubGet() async {
  try {
    // Use the same flutter binary resolution strategy as in _handleCreate.
    final flutterBinary = Platform.environment['MANGO_FLUTTER_BIN'] ?? 'flutter';

    stdout.writeln('Running "$flutterBinary pub get"...');
    final result = await Process.run(flutterBinary, ['pub', 'get']);
    if (result.stdout is String && (result.stdout as String).isNotEmpty) {
      stdout.write(result.stdout);
    }
    if (result.stderr is String && (result.stderr as String).isNotEmpty) {
      stderr.write(result.stderr);
    }
    if (result.exitCode != 0) {
      stdout.writeln(
        'flutter pub get exited with code ${result.exitCode}. '
        'You may need to run it manually.',
      );
    }
  } catch (e) {
    stdout.writeln(
      'Unable to execute "flutter pub get" automatically: $e',
    );
  }
}
