import 'dart:io';

import 'package:path/path.dart' as p;

import '../config/config_loader.dart';

/// Creates or replaces a minimal `lib/main.dart` that wires the generated
/// `example_feature` with the chosen state management setup.
///
/// If an existing `lib/main.dart` is found, it is backed up to
/// `lib/main_mango_backup.dart` the first time we overwrite it.
class MainScaffolder {
  const MainScaffolder._();

  static Future<void> generateMain(GeneratorConfig config) async {
    final libDir = Directory('lib');
    if (!await libDir.exists()) {
      await libDir.create(recursive: true);
    }

    final mainFile = File(p.join(libDir.path, 'main.dart'));
    final backupFile = File(p.join(libDir.path, 'main_mango_backup.dart'));

    if (await mainFile.exists() && !await backupFile.exists()) {
      await backupFile.writeAsString(await mainFile.readAsString());
    }

    final content = _buildMainContent(config);
    await mainFile.writeAsString(content);
  }

  static String _buildMainContent(GeneratorConfig config) {
    // For now, both Cubit and Bloc variants are wired using flutter_bloc +
    // MultiBlocProvider. The generated example uses a single Cubit class.
    return '''
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/constants/app_constants.dart';
import 'core/network/api_client.dart';
import 'features/example_feature/data/repositories/example_feature_repository_impl.dart';
import 'features/example_feature/domain/usecases/load_example.dart';
import 'features/example_feature/presentation/cubit/example_feature_cubit.dart';
import 'features/example_feature/presentation/pages/example_feature_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Very small, inline composition of the example dependencies so the
    // generated app runs out of the box.
    final apiClient = ApiClient();
    final exampleRepository =
        ExampleFeatureRepositoryImpl(apiClient: apiClient);
    final loadExample = LoadExample(exampleRepository);

    return MultiBlocProvider(
      providers: [
        BlocProvider<ExampleFeatureCubit>(
          create: (_) => ExampleFeatureCubit(loadExample),
        ),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          useMaterial3: true,
        ),
        home: const ExampleFeaturePage(),
      ),
    );
  }
}
''';
  }
}


