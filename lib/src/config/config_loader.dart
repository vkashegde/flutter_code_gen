import 'dart:io';

import 'package:yaml/yaml.dart';

/// Supported high-level architectures.
enum Architecture {
  mvc,
  mvvm,
  clean;

  static Architecture fromString(String value) {
    switch (value.toLowerCase()) {
      case 'mvc':
        return Architecture.mvc;
      case 'mvvm':
        return Architecture.mvvm;
      case 'clean':
      case 'clean_architecture':
        return Architecture.clean;
      default:
        return Architecture.clean;
    }
  }

  String get asConfigValue {
    switch (this) {
      case Architecture.mvc:
        return 'mvc';
      case Architecture.mvvm:
        return 'mvvm';
      case Architecture.clean:
        return 'clean';
    }
  }
}

/// State management approach for presentation layer.
enum StateManagement {
  cubit,
  bloc;

  static StateManagement fromString(String value) {
    switch (value.toLowerCase()) {
      case 'cubit':
        return StateManagement.cubit;
      case 'bloc':
        return StateManagement.bloc;
      default:
        return StateManagement.cubit;
    }
  }

  String get asConfigValue {
    switch (this) {
      case StateManagement.cubit:
        return 'cubit';
      case StateManagement.bloc:
        return 'bloc';
    }
  }
}

/// HTTP client package to scaffold.
enum NetworkPackage {
  http,
  dio;

  static NetworkPackage fromString(String value) {
    switch (value.toLowerCase()) {
      case 'dio':
        return NetworkPackage.dio;
      case 'http':
      default:
        return NetworkPackage.http;
    }
  }

  String get asConfigValue {
    switch (this) {
      case NetworkPackage.http:
        return 'http';
      case NetworkPackage.dio:
        return 'dio';
    }
  }
}

/// High-level generator configuration, loaded from clean_arch.yaml.
class GeneratorConfig {
  GeneratorConfig({
    required this.featureRoot,
    required this.testRoot,
    required this.useFreezed,
    required this.stateManagement,
    required this.architecture,
    required this.networkPackage,
  });

  /// Root folder where features will be generated (usually under `lib/`).
  String featureRoot;

  /// Root folder for feature tests.
  String testRoot;

  /// Whether to use Freezed-based templates (currently informational only).
  bool useFreezed;

  /// State management for presentation layer.
  StateManagement stateManagement;

  /// Overall architecture of the project.
  Architecture architecture;

  /// Selected HTTP client package for generated network layer.
  NetworkPackage networkPackage;

  factory GeneratorConfig.defaultConfig() {
    return GeneratorConfig(
      featureRoot: 'lib/features',
      testRoot: 'test/features',
      useFreezed: false,
      stateManagement: StateManagement.cubit,
      architecture: Architecture.clean,
      networkPackage: NetworkPackage.http,
    );
  }

  static Future<GeneratorConfig> load(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      // If config doesn't exist yet, fall back to defaults.
      return GeneratorConfig.defaultConfig();
    }

    final content = await file.readAsString();
    final doc = loadYaml(content);

    if (doc is! YamlMap) {
      return GeneratorConfig.defaultConfig();
    }

    final root = doc['generator'] as YamlMap?;
    if (root == null) {
      return GeneratorConfig.defaultConfig();
    }

    final featureRoot = root['feature_root'] as String? ?? 'lib/features';
    final testRoot = root['test_root'] as String? ?? 'test/features';
    final useFreezed = root['use_freezed'] as bool? ?? false;

    final stateManagementValue =
        (root['state_management'] as String?) ?? 'cubit';
    final architectureValue = (root['architecture'] as String?) ?? 'clean';
    final networkPackageValue =
        (root['network_package'] as String?) ?? 'http';

    return GeneratorConfig(
      featureRoot: featureRoot,
      testRoot: testRoot,
      useFreezed: useFreezed,
      stateManagement: StateManagement.fromString(stateManagementValue),
      architecture: Architecture.fromString(architectureValue),
      networkPackage: NetworkPackage.fromString(networkPackageValue),
    );
  }

  Map<String, Object?> toYamlMap() {
    return <String, Object?>{
      'generator': <String, Object?>{
        'feature_root': featureRoot,
        'test_root': testRoot,
        'use_freezed':
            useFreezed, // TODO: wire into Freezed-based templates later.
        'state_management': stateManagement.asConfigValue,
        'architecture': architecture.asConfigValue,
        'network_package': networkPackage.asConfigValue,
      },
    };
  }
}

/// Utility to load and write generator configuration YAML.
abstract class ConfigLoader {
  static Future<GeneratorConfig> load(String path) {
    return GeneratorConfig.load(path);
  }

  static void writeConfigSync(String path, GeneratorConfig config) {
    final file = File(path);
    if (!file.parent.existsSync()) {
      file.parent.createSync(recursive: true);
    }

    final yamlContent = _toYaml(config.toYamlMap());
    file.writeAsStringSync(yamlContent);
  }

  static String _toYaml(Map<String, Object?> data, {int indent = 0}) {
    final buffer = StringBuffer();
    final indentStr = ' ' * indent;

    for (final entry in data.entries) {
      final key = entry.key;
      final value = entry.value;

      if (value is Map<String, Object?>) {
        buffer.writeln('$indentStr$key:');
        buffer.write(_toYaml(value, indent: indent + 2));
      } else if (value is bool || value is num) {
        buffer.writeln('$indentStr$key: $value');
      } else if (value == null) {
        buffer.writeln('$indentStr$key:');
      } else {
        buffer.writeln('$indentStr$key: $value');
      }
    }

    return buffer.toString();
  }
}
