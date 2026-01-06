import 'dart:io';

import 'package:path/path.dart' as p;

import '../config/config_loader.dart';

/// Generates shared `lib/core` scaffolding such as constants, networking and
/// small utilities, based on the current [GeneratorConfig].
class CoreScaffolder {
  const CoreScaffolder._();

  static Future<void> generateCore(GeneratorConfig config) async {
    final coreDir = Directory(p.join('lib', 'core'));
    final constantsDir = Directory(p.join(coreDir.path, 'constants'));
    final networkDir = Directory(p.join(coreDir.path, 'network'));
    final utilsDir = Directory(p.join(coreDir.path, 'utils'));

    await Future.wait([
      coreDir.create(recursive: true),
      constantsDir.create(recursive: true),
      networkDir.create(recursive: true),
      utilsDir.create(recursive: true),
    ]);

    await _writeIfAbsent(
      File(p.join(constantsDir.path, 'app_constants.dart')),
      '''
class AppConstants {
  const AppConstants._();

  static const String appName = 'Mango Example App';

  /// Base URL used for the example feature network calls.
  ///
  /// Currently points to JSONPlaceholder (https://jsonplaceholder.typicode.com)
  /// so the generated example feature has real data out of the box.
  static const String baseUrl = 'https://jsonplaceholder.typicode.com';
}
''',
    );

    await _writeIfAbsent(
      File(p.join(networkDir.path, 'endpoints.dart')),
      '''
class ApiEndpoints {
  const ApiEndpoints._();

  /// Example endpoint returning a list of posts.
  static const String posts = '/posts';
}
''',
    );

    await _writeApiClient(networkDir: networkDir, config: config);

    await _writeIfAbsent(
      File(p.join(utilsDir.path, 'logger.dart')),
      '''
import 'dart:developer' as developer;

/// Very small logging helper used by generated code.
class Logger {
  const Logger._();

  static void log(
    String message, {
    String name = 'Mango',
    Object? error,
    StackTrace? stackTrace,
  }) {
    developer.log(
      message,
      name: name,
      error: error,
      stackTrace: stackTrace,
    );
  }
}
''',
    );
  }

  static Future<void> _writeApiClient({
    required Directory networkDir,
    required GeneratorConfig config,
  }) async {
    final file = File(p.join(networkDir.path, 'api_client.dart'));

    if (await file.exists()) {
      return;
    }

    final buffer = StringBuffer()
      ..writeln("import 'dart:convert';")
      ..writeln("import 'dart:io';")
      ..writeln()
      ..writeln("import '../constants/app_constants.dart';");

    switch (config.networkPackage) {
      case NetworkPackage.http:
        buffer
          ..writeln("import 'package:http/http.dart' as http;")
          ..writeln()
          ..writeln('/// Simple wrapper around `package:http` used by generated code.')
          ..writeln('class ApiClient {')
          ..writeln('  ApiClient({http.Client? httpClient})')
          ..writeln('      : _httpClient = httpClient ?? http.Client();')
          ..writeln()
          ..writeln('  final http.Client _httpClient;')
          ..writeln()
          ..writeln('  /// Performs a GET request and returns a JSON list.')
          ..writeln(
              '  Future<List<Map<String, dynamic>>> getJsonList(String path) async {')
          ..writeln(
              "    final uri = Uri.parse('\${AppConstants.baseUrl}\$path');")
          ..writeln('    final response = await _httpClient.get(uri);')
          ..writeln('    if (response.statusCode >= 200 &&')
          ..writeln('        response.statusCode < 300) {')
          ..writeln('      final decoded = jsonDecode(response.body);')
          ..writeln('      if (decoded is List) {')
          ..writeln(
              '        return decoded.cast<Map<String, dynamic>>();')
          ..writeln('      }')
          ..writeln(
              "      throw const FormatException('Expected a JSON list');")
          ..writeln('    }')
          ..writeln(
              "    throw HttpException('Request failed (\${response.statusCode})', uri: uri);")
          ..writeln('  }')
          ..writeln('}');
        break;
      case NetworkPackage.dio:
        buffer
          ..writeln("import 'package:dio/dio.dart';")
          ..writeln()
          ..writeln('/// Simple wrapper around `package:dio` used by generated code.')
          ..writeln('class ApiClient {')
          ..writeln('  ApiClient({Dio? dio})')
          ..writeln(
              '      : _dio = dio ?? Dio(BaseOptions(baseUrl: AppConstants.baseUrl));')
          ..writeln()
          ..writeln('  final Dio _dio;')
          ..writeln()
          ..writeln('  /// Performs a GET request and returns a JSON list.')
          ..writeln(
              '  Future<List<Map<String, dynamic>>> getJsonList(String path) async {')
          ..writeln(
              '    final response = await _dio.get<List<dynamic>>(path);')
          ..writeln('    final data = response.data ?? <dynamic>[];')
          ..writeln(
              '    return data.cast<Map<String, dynamic>>();')
          ..writeln('  }')
          ..writeln('}');
        break;
    }

    await file.create(recursive: true);
    await file.writeAsString('${buffer.toString()}\n');
  }

  static Future<void> _writeIfAbsent(File file, String content) async {
    if (await file.exists()) {
      return;
    }

    await file.create(recursive: true);
    await file.writeAsString(content);
  }
}


