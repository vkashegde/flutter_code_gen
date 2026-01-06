import 'dart:io';

import 'package:path/path.dart' as p;

import '../config/config_loader.dart';

/// Adds real, working code to the generated `example_feature` so that it can
/// fetch data from an open API (JSONPlaceholder) and display it in the UI.
///
/// This keeps regular feature generation minimal/agnostic while still giving
/// you a fully wired example flow end‑to‑end.
class ExampleFeatureWiring {
  const ExampleFeatureWiring._();

  static Future<void> apply({required GeneratorConfig config}) async {
    final featureRoot =
        Directory(p.join(config.featureRoot, 'example_feature'));
    if (!await featureRoot.exists()) {
      // If, for some reason, the example feature was not generated, bail out.
      return;
    }

    await _writeDomainLayer(config);
    await _writeDataLayer(config);
    await _writePresentationLayer(config);
  }

  static Future<void> _writeDomainLayer(GeneratorConfig config) async {
    final domainDir = Directory(
      p.join(config.featureRoot, 'example_feature', 'domain'),
    );
    final entitiesDir = Directory(p.join(domainDir.path, 'entities'));
    final repositoriesDir = Directory(p.join(domainDir.path, 'repositories'));
    final usecasesDir = Directory(p.join(domainDir.path, 'usecases'));

    await Future.wait([
      entitiesDir.create(recursive: true),
      repositoriesDir.create(recursive: true),
      usecasesDir.create(recursive: true),
    ]);

    // ExampleItem entity.
    await File(p.join(entitiesDir.path, 'example_item.dart'))
        .writeAsString('''
class ExampleItem {
  const ExampleItem({
    required this.id,
    required this.title,
    required this.body,
  });

  final int id;
  final String title;
  final String body;
}
''');

    // Repository interface.
    await File(p.join(repositoriesDir.path, 'example_feature_repository.dart'))
        .writeAsString('''
import '../entities/example_item.dart';

abstract class ExampleFeatureRepository {
  Future<List<ExampleItem>> loadExampleItems();
}
''');

    // Use case.
    await File(p.join(usecasesDir.path, 'load_example.dart')).writeAsString('''
import '../entities/example_item.dart';
import '../repositories/example_feature_repository.dart';

class LoadExample {
  const LoadExample(this._repository);

  final ExampleFeatureRepository _repository;

  Future<List<ExampleItem>> call() {
    return _repository.loadExampleItems();
  }
}
''');
  }

  static Future<void> _writeDataLayer(GeneratorConfig config) async {
    final dataDir = Directory(
      p.join(config.featureRoot, 'example_feature', 'data'),
    );
    final modelsDir = Directory(p.join(dataDir.path, 'models'));
    final repositoriesDir = Directory(p.join(dataDir.path, 'repositories'));

    await Future.wait([
      modelsDir.create(recursive: true),
      repositoriesDir.create(recursive: true),
    ]);

    // DTO + mapper.
    await File(p.join(modelsDir.path, 'example_item_dto.dart'))
        .writeAsString('''
import '../../domain/entities/example_item.dart';

class ExampleItemDto {
  const ExampleItemDto({
    required this.id,
    required this.title,
    required this.body,
  });

  final int id;
  final String title;
  final String body;

  factory ExampleItemDto.fromJson(Map<String, dynamic> json) {
    return ExampleItemDto(
      id: json['id'] as int,
      title: (json['title'] as String?) ?? '',
      body: (json['body'] as String?) ?? '',
    );
  }

  ExampleItem toDomain() {
    return ExampleItem(
      id: id,
      title: title,
      body: body,
    );
  }
}
''');

    // Repository implementation using ApiClient + JSONPlaceholder posts.
    final repoDir = repositoriesDir;
    final coreNetworkApiPath = p
        .relative(
          p.join('lib', 'core', 'network', 'api_client.dart'),
          from: repoDir.path,
        )
        .replaceAll(r'\\', '/');
    final coreNetworkEndpointsPath = p
        .relative(
          p.join('lib', 'core', 'network', 'endpoints.dart'),
          from: repoDir.path,
        )
        .replaceAll(r'\\', '/');

    await File(
      p.join(repositoriesDir.path, 'example_feature_repository_impl.dart'),
    ).writeAsString('''
import '$coreNetworkApiPath';
import '$coreNetworkEndpointsPath';

import '../../domain/entities/example_item.dart';
import '../../domain/repositories/example_feature_repository.dart';
import '../models/example_item_dto.dart';

class ExampleFeatureRepositoryImpl implements ExampleFeatureRepository {
  const ExampleFeatureRepositoryImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  @override
  Future<List<ExampleItem>> loadExampleItems() async {
    final jsonList = await _apiClient.getJsonList(ApiEndpoints.posts);
    return jsonList
        .map(ExampleItemDto.fromJson)
        .map((dto) => dto.toDomain())
        .toList();
  }
}
''');
  }

  static Future<void> _writePresentationLayer(GeneratorConfig config) async {
    final presentationDir = Directory(
      p.join(config.featureRoot, 'example_feature', 'presentation'),
    );
    final cubitDir = Directory(p.join(presentationDir.path, 'cubit'));
    final pagesDir = Directory(p.join(presentationDir.path, 'pages'));

    await Future.wait([
      cubitDir.create(recursive: true),
      pagesDir.create(recursive: true),
    ]);

    // State.
    await File(p.join(cubitDir.path, 'example_feature_state.dart'))
        .writeAsString('''
import '../../domain/entities/example_item.dart';

enum ExampleFeatureStatus { initial, loading, success, failure }

class ExampleFeatureState {
  const ExampleFeatureState({
    this.status = ExampleFeatureStatus.initial,
    this.items = const <ExampleItem>[],
    this.errorMessage,
  });

  final ExampleFeatureStatus status;
  final List<ExampleItem> items;
  final String? errorMessage;

  ExampleFeatureState copyWith({
    ExampleFeatureStatus? status,
    List<ExampleItem>? items,
    String? errorMessage,
  }) {
    return ExampleFeatureState(
      status: status ?? this.status,
      items: items ?? this.items,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}
''');

    // Cubit.
    await File(p.join(cubitDir.path, 'example_feature_cubit.dart'))
        .writeAsString('''
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/load_example.dart';
import 'example_feature_state.dart';

class ExampleFeatureCubit extends Cubit<ExampleFeatureState> {
  ExampleFeatureCubit(this._loadExample)
      : super(const ExampleFeatureState());

  final LoadExample _loadExample;

  Future<void> loadExample() async {
    emit(state.copyWith(status: ExampleFeatureStatus.loading));
    try {
      final items = await _loadExample();
      emit(
        state.copyWith(
          status: ExampleFeatureStatus.success,
          items: items,
        ),
      );
    } catch (e, stackTrace) {
      emit(
        state.copyWith(
          status: ExampleFeatureStatus.failure,
          errorMessage: e.toString(),
        ),
      );
    }
  }
}
''');

    // Simple page that displays the list of posts.
    await File(p.join(pagesDir.path, 'example_feature_page.dart'))
        .writeAsString('''
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/example_feature_cubit.dart';
import '../cubit/example_feature_state.dart';

class ExampleFeaturePage extends StatefulWidget {
  const ExampleFeaturePage({super.key});

  @override
  State<ExampleFeaturePage> createState() => _ExampleFeaturePageState();
}

class _ExampleFeaturePageState extends State<ExampleFeaturePage> {
  @override
  void initState() {
    super.initState();
    // Trigger the initial load.
    context.read<ExampleFeatureCubit>().loadExample();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Example Feature'),
      ),
      body: BlocBuilder<ExampleFeatureCubit, ExampleFeatureState>(
        builder: (context, state) {
          switch (state.status) {
            case ExampleFeatureStatus.loading:
              return const Center(child: CircularProgressIndicator());
            case ExampleFeatureStatus.failure:
              return Center(
                child: Text(state.errorMessage ?? 'Something went wrong'),
              );
            case ExampleFeatureStatus.success:
              if (state.items.isEmpty) {
                return const Center(child: Text('No items'));
              }
              return ListView.builder(
                itemCount: state.items.length,
                itemBuilder: (context, index) {
                  final item = state.items[index];
                  return ListTile(
                    title: Text(item.title),
                    subtitle: Text(item.body),
                  );
                },
              );
            case ExampleFeatureStatus.initial:
            default:
              return const SizedBox.shrink();
          }
        },
      ),
    );
  }
}
''');
  }
}


