
enum LeanDataMode {
  local,
  remote,
  both;

  bool get hasLocal => this != LeanDataMode.remote;
  bool get hasRemote => this != LeanDataMode.local;

  static LeanDataMode? fromAnswer(String? answer) => switch (answer?.trim()) {
        '1' => LeanDataMode.local,
        '2' => LeanDataMode.remote,
        '3' => LeanDataMode.both,
        _ => null,
      };
}

const entityTemplate = r'''
import 'package:equatable/equatable.dart';

class __Name__Entity extends Equatable {
  final int? id;
  final String name;
  final DateTime createdAt;

  const __Name__Entity({
    this.id,
    required this.name,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, name, createdAt];
}
''';

const repositoryTemplate = r'''
import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/__snake___entity.dart';

abstract class __Name__Repository {
  Future<Either<Failure, List<__Name__Entity>>> getAll(String search);
  Future<Either<Failure, void>> add(__Name__Entity item);
  Future<Either<Failure, void>> update(__Name__Entity item);
  Future<Either<Failure, void>> delete(int id);
}
''';

const useCasesTemplate = r'''
import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/__snake___entity.dart';
import '../repositories/__snake___repository.dart';

class Get__Name__List implements UseCase<List<__Name__Entity>, String> {
  Get__Name__List(this._repository);
  final __Name__Repository _repository;

  @override
  Future<Either<Failure, List<__Name__Entity>>> call(String search) =>
      _repository.getAll(search);
}

class Add__Name__ implements UseCase<void, __Name__Entity> {
  Add__Name__(this._repository);
  final __Name__Repository _repository;

  @override
  Future<Either<Failure, void>> call(__Name__Entity item) =>
      _repository.add(item);
}

class Update__Name__ implements UseCase<void, __Name__Entity> {
  Update__Name__(this._repository);
  final __Name__Repository _repository;

  @override
  Future<Either<Failure, void>> call(__Name__Entity item) =>
      _repository.update(item);
}

class Delete__Name__ implements UseCase<void, int> {
  Delete__Name__(this._repository);
  final __Name__Repository _repository;

  @override
  Future<Either<Failure, void>> call(int id) => _repository.delete(id);
}
''';

String modelTemplate(LeanDataMode mode) {
  final b = StringBuffer(r'''
import '../../domain/entities/__snake___entity.dart';

class __Name__Model extends __Name__Entity {
  const __Name__Model({
    super.id,
    required super.name,
    required super.createdAt,
  });

  factory __Name__Model.fromEntity(__Name__Entity e) {
    return __Name__Model(id: e.id, name: e.name, createdAt: e.createdAt);
  }
''');

  if (mode.hasLocal) {
    b.write(r'''

  factory __Name__Model.fromMap(Map<String, dynamic> map) {
    return __Name__Model(
      id: map['id'] as int?,
      name: map['name'] as String? ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        map['created_at'] as int? ?? 0,
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }
''');
  }

  if (mode.hasRemote) {
    b.write(r'''

  factory __Name__Model.fromJson(Map<String, dynamic> json) {
    return __Name__Model(
      id: (json['id'] as num?)?.toInt(),
      name: json['name']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'created_at': createdAt.toIso8601String(),
    };
  }
''');
  }

  b.write('}\n');
  return b.toString();
}

String localDataSourceTemplate(LeanDataMode mode) {
  final withCache = mode == LeanDataMode.both;
  final b = StringBuffer();
  if (withCache) b.write("import 'package:sqflite/sqflite.dart';\n\n");
  b.write(r'''
import '../../../../core/database/app_database.dart';
import '../../../../core/error/exceptions.dart';
import '../models/__snake___model.dart';

abstract class __Name__LocalDataSource {
  Future<List<__Name__Model>> getAll(String search);
''');
  if (withCache) {
    b.write('  Future<void> saveAll(List<__Name__Model> items);\n');
  } else {
    b.write(r'''
  Future<void> add(__Name__Model item);
  Future<void> update(__Name__Model item);
  Future<void> delete(int id);
''');
  }
  b.write(r'''
}

class __Name__LocalDataSourceImpl implements __Name__LocalDataSource {
  __Name__LocalDataSourceImpl(this._appDatabase);
  final AppDatabase _appDatabase;

  static const _table = '__snake__';

  @override
  Future<List<__Name__Model>> getAll(String search) async {
    try {
      final db = await _appDatabase.database;
      final rows = await db.query(
        _table,
        where: search.isEmpty ? null : 'name LIKE ?',
        whereArgs: search.isEmpty ? null : ['%$search%'],
        orderBy: 'created_at DESC',
      );
      return rows.map((row) => __Name__Model.fromMap(row)).toList();
    } catch (_) {
      throw const CacheException('Could not load data');
    }
  }
''');
  if (withCache) {
    b.write(r'''

  @override
  Future<void> saveAll(List<__Name__Model> items) async {
    try {
      final db = await _appDatabase.database;
      await db.transaction((txn) async {
        await txn.delete(_table);
        final batch = txn.batch();
        for (final item in items) {
          batch.insert(
            _table,
            item.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        await batch.commit(noResult: true);
      });
    } catch (_) {
      throw const CacheException('Could not save the offline copy');
    }
  }
}
''');
  } else {
    b.write(r'''

  @override
  Future<void> add(__Name__Model item) async {
    try {
      final db = await _appDatabase.database;
      await db.insert(_table, item.toMap());
    } catch (_) {
      throw const CacheException('Could not save');
    }
  }

  @override
  Future<void> update(__Name__Model item) async {
    try {
      final db = await _appDatabase.database;
      await db.update(
        _table,
        item.toMap(),
        where: 'id = ?',
        whereArgs: [item.id],
      );
    } catch (_) {
      throw const CacheException('Could not update');
    }
  }

  @override
  Future<void> delete(int id) async {
    try {
      final db = await _appDatabase.database;
      await db.delete(_table, where: 'id = ?', whereArgs: [id]);
    } catch (_) {
      throw const CacheException('Could not delete');
    }
  }
}
''');
  }
  return b.toString();
}

const tableSqlTemplate = r"""
    '''
    CREATE TABLE IF NOT EXISTS __snake__(
      id INTEGER PRIMARY KEY,
      name TEXT NOT NULL,
      created_at INTEGER NOT NULL
    )
    ''',
""";

const remoteDataSourceTemplate = r'''
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_urls.dart';
import '../models/__snake___model.dart';

abstract class __Name__RemoteDataSource {
  Future<List<__Name__Model>> getAll();
  Future<void> add(__Name__Model item);
  Future<void> update(__Name__Model item);
  Future<void> delete(int id);
}

class __Name__RemoteDataSourceImpl implements __Name__RemoteDataSource {
  __Name__RemoteDataSourceImpl(this._api);
  final ApiClient _api;

  @override
  Future<List<__Name__Model>> getAll() async {
    final data = await _api.get(ApiUrls.__name__);
    final list = data is Map<String, dynamic> ? data['data'] : data;
    if (list is! List) {
      throw const ServerException('Unexpected response from the server');
    }
    return list
        .whereType<Map<String, dynamic>>()
        .map((json) => __Name__Model.fromJson(json))
        .toList();
  }

  @override
  Future<void> add(__Name__Model item) async {
    await _api.post(ApiUrls.__name__, data: item.toJson());
  }

  @override
  Future<void> update(__Name__Model item) async {
    await _api.put('${ApiUrls.__name__}/${item.id}', data: item.toJson());
  }

  @override
  Future<void> delete(int id) async {
    await _api.delete('${ApiUrls.__name__}/$id');
  }
}
''';

const apiUrlTemplate = "  static const __name__ = '/__snake__';\n";

String repositoryImplTemplate(LeanDataMode mode) {
  const header = r'''
import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/handle_exception.dart';
import '../../domain/entities/__snake___entity.dart';
import '../../domain/repositories/__snake___repository.dart';
''';

  switch (mode) {
    case LeanDataMode.local:
      return header +
          r'''
import '../datasources/__snake___local_datasource.dart';
import '../models/__snake___model.dart';

class __Name__RepositoryImpl implements __Name__Repository {
  __Name__RepositoryImpl(this._local);
  final __Name__LocalDataSource _local;

  @override
  Future<Either<Failure, List<__Name__Entity>>> getAll(String search) {
    return handleException(() => _local.getAll(search));
  }

  @override
  Future<Either<Failure, void>> add(__Name__Entity item) {
    return handleException(() => _local.add(__Name__Model.fromEntity(item)));
  }

  @override
  Future<Either<Failure, void>> update(__Name__Entity item) {
    return handleException(
      () => _local.update(__Name__Model.fromEntity(item)),
    );
  }

  @override
  Future<Either<Failure, void>> delete(int id) {
    return handleException(() => _local.delete(id));
  }
}
''';

    case LeanDataMode.remote:
      return header +
          r'''
import '../datasources/__snake___remote_datasource.dart';
import '../models/__snake___model.dart';

class __Name__RepositoryImpl implements __Name__Repository {
  __Name__RepositoryImpl(this._remote);
  final __Name__RemoteDataSource _remote;

  @override
  Future<Either<Failure, List<__Name__Entity>>> getAll(String search) {
    return handleException(() async {
      final items = await _remote.getAll();
      if (search.isEmpty) return items;
      final q = search.toLowerCase();
      return items.where((e) => e.name.toLowerCase().contains(q)).toList();
    });
  }

  @override
  Future<Either<Failure, void>> add(__Name__Entity item) {
    return handleException(() => _remote.add(__Name__Model.fromEntity(item)));
  }

  @override
  Future<Either<Failure, void>> update(__Name__Entity item) {
    return handleException(
      () => _remote.update(__Name__Model.fromEntity(item)),
    );
  }

  @override
  Future<Either<Failure, void>> delete(int id) {
    return handleException(() => _remote.delete(id));
  }
}
''';

    case LeanDataMode.both:
      return header +
          r'''
import '../../../../core/error/exceptions.dart';
import '../datasources/__snake___local_datasource.dart';
import '../datasources/__snake___remote_datasource.dart';
import '../models/__snake___model.dart';

class __Name__RepositoryImpl implements __Name__Repository {
  __Name__RepositoryImpl(this._remote, this._local);
  final __Name__RemoteDataSource _remote;
  final __Name__LocalDataSource _local;

  @override
  Future<Either<Failure, List<__Name__Entity>>> getAll(String search) {
    return handleException(() async {
      if (search.isEmpty) {
        try {
          final fresh = await _remote.getAll();
          await _local.saveAll(fresh);
        } on AppException {
          final cached = await _local.getAll(search);
          if (cached.isEmpty) rethrow;
          return cached;
        }
      }
      return _local.getAll(search);
    });
  }

  @override
  Future<Either<Failure, void>> add(__Name__Entity item) {
    return handleException(() => _remote.add(__Name__Model.fromEntity(item)));
  }

  @override
  Future<Either<Failure, void>> update(__Name__Entity item) {
    return handleException(
      () => _remote.update(__Name__Model.fromEntity(item)),
    );
  }

  @override
  Future<Either<Failure, void>> delete(int id) {
    return handleException(() => _remote.delete(id));
  }
}
''';
  }
}

const eventTemplate = r'''
import 'package:equatable/equatable.dart';

import '../../../domain/entities/__snake___entity.dart';

sealed class __Name__Event extends Equatable {
  const __Name__Event();

  @override
  List<Object?> get props => [];
}

class Load__Name__List extends __Name__Event {
  const Load__Name__List({this.search = ''});
  final String search;

  @override
  List<Object?> get props => [search];
}

class Save__Name__Pressed extends __Name__Event {
  const Save__Name__Pressed(this.name);
  final String name;

  @override
  List<Object?> get props => [name];
}

class Edit__Name__Pressed extends __Name__Event {
  const Edit__Name__Pressed(this.item);
  final __Name__Entity item;

  @override
  List<Object?> get props => [item];
}

class Cancel__Name__Edit extends __Name__Event {
  const Cancel__Name__Edit();
}

class Delete__Name__Pressed extends __Name__Event {
  const Delete__Name__Pressed(this.id);
  final int id;

  @override
  List<Object?> get props => [id];
}
''';

const stateTemplate = r'''
import 'package:equatable/equatable.dart';

import '../../../domain/entities/__snake___entity.dart';

sealed class __Name__State extends Equatable {
  const __Name__State();

  @override
  List<Object?> get props => [];
}

class __Name__Initial extends __Name__State {
  const __Name__Initial();
}

class __Name__Loading extends __Name__State {
  const __Name__Loading();
}

class __Name__Loaded extends __Name__State {
  const __Name__Loaded(this.items, this.editing);
  final List<__Name__Entity> items;
  final __Name__Entity? editing;

  @override
  List<Object?> get props => [items, editing];
}

class __Name__Error extends __Name__State {
  const __Name__Error(this.message);
  final String message;

  @override
  List<Object?> get props => [message];
}
''';

const blocTemplate = r'''
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/__snake___entity.dart';
import '../../domain/usecases/__snake___usecases.dart';
import 'event/__snake___event.dart';
import 'state/__snake___state.dart';

class __Name__Bloc extends Bloc<__Name__Event, __Name__State> {
  final Get__Name__List getList;
  final Add__Name__ addItem;
  final Update__Name__ updateItem;
  final Delete__Name__ deleteItem;

  String _search = '';
  __Name__Entity? _editing;

  __Name__Bloc({
    required this.getList,
    required this.addItem,
    required this.updateItem,
    required this.deleteItem,
  }) : super(const __Name__Initial()) {
    on<Load__Name__List>(_onLoad);
    on<Save__Name__Pressed>(_onSave);
    on<Edit__Name__Pressed>(_onEdit);
    on<Cancel__Name__Edit>(_onCancelEdit);
    on<Delete__Name__Pressed>(_onDelete);
  }

  Future<void> _onLoad(
    Load__Name__List event,
    Emitter<__Name__State> emit,
  ) async {
    _search = event.search;
    if (state is! __Name__Loaded) emit(const __Name__Loading());

    final result = await getList(_search);
    result.fold(
      (failure) => emit(__Name__Error(failure.message)),
      (items) => emit(__Name__Loaded(items, _editing)),
    );
  }

  Future<void> _onSave(
    Save__Name__Pressed event,
    Emitter<__Name__State> emit,
  ) async {
    final item = __Name__Entity(
      id: _editing?.id,
      name: event.name,
      createdAt: _editing?.createdAt ?? DateTime.now(),
    );

    final result =
        _editing == null ? await addItem(item) : await updateItem(item);

    result.fold(
      (failure) => emit(__Name__Error(failure.message)),
      (_) {
        _editing = null;
        add(Load__Name__List(search: _search));
      },
    );
  }

  void _onEdit(Edit__Name__Pressed event, Emitter<__Name__State> emit) {
    _editing = event.item;
    add(Load__Name__List(search: _search));
  }

  void _onCancelEdit(Cancel__Name__Edit event, Emitter<__Name__State> emit) {
    _editing = null;
    add(Load__Name__List(search: _search));
  }

  Future<void> _onDelete(
    Delete__Name__Pressed event,
    Emitter<__Name__State> emit,
  ) async {
    if (_editing?.id == event.id) _editing = null;
    final result = await deleteItem(event.id);
    result.fold(
      (failure) => emit(__Name__Error(failure.message)),
      (_) => add(Load__Name__List(search: _search)),
    );
  }
}
''';

const pageTemplate = r'''
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/service_locator.dart';
import '../../domain/entities/__snake___entity.dart';
import '../bloc/__snake___bloc.dart';
import '../bloc/event/__snake___event.dart';
import '../bloc/state/__snake___state.dart';

class __Name__Screen extends StatelessWidget {
  const __Name__Screen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<__Name__Bloc>()..add(const Load__Name__List()),
      child: const __Name__Page(),
    );
  }
}

class __Name__Page extends StatefulWidget {
  const __Name__Page({super.key});

  @override
  State<__Name__Page> createState() => ___Name__PageState();
}

class ___Name__PageState extends State<__Name__Page> {
  final _nameController = TextEditingController();
  final _searchController = TextEditingController();

  __Name__Bloc get _bloc => context.read<__Name__Bloc>();

  @override
  void dispose() {
    _nameController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onSavePressed() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name is required')),
      );
      return;
    }
    _bloc.add(Save__Name__Pressed(name));
    _nameController.clear();
  }

  void _onItemTapped(__Name__Entity item) {
    _nameController.text = item.name;
    _bloc.add(Edit__Name__Pressed(item));
  }

  void _onCancelPressed() {
    _nameController.clear();
    _bloc.add(const Cancel__Name__Edit());
  }

  Future<void> _onRefresh() async {
    _bloc.add(Load__Name__List(search: _searchController.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('__title__')),
      body: BlocBuilder<__Name__Bloc, __Name__State>(
        builder: (context, state) {
          final editing = state is __Name__Loaded ? state.editing : null;
          return Column(
            children: [
              _buildForm(isEditing: editing != null),
              Expanded(child: _buildBody(state)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildForm({required bool isEditing}) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          TextField(
            controller: _nameController,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _onSavePressed(),
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              ElevatedButton(
                onPressed: _onSavePressed,
                child: Text(isEditing ? 'Update' : 'Add'),
              ),
              if (isEditing)
                TextButton(
                  onPressed: _onCancelPressed,
                  child: const Text('Cancel'),
                ),
            ],
          ),
          TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              labelText: 'Search',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (text) =>
                _bloc.add(Load__Name__List(search: text.trim())),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(__Name__State state) {
    if (state is __Name__Loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state is __Name__Error) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(state.message, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            ElevatedButton(onPressed: _onRefresh, child: const Text('Retry')),
          ],
        ),
      );
    }
    if (state is __Name__Loaded) {
      return RefreshIndicator(
        onRefresh: _onRefresh,
        child: state.items.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 120),
                  Center(child: Text('No data yet')),
                ],
              )
            : ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: state.items.length,
                itemBuilder: (context, i) {
                  final item = state.items[i];
                  return ListTile(
                    title: Text(item.name),
                    subtitle: Text(_formatDate(item.createdAt)),
                    onTap: () => _onItemTapped(item),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: item.id == null
                          ? null
                          : () => _bloc.add(Delete__Name__Pressed(item.id!)),
                    ),
                  );
                },
              ),
      );
    }
    return const SizedBox.shrink();
  }

  String _formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';
}
''';

String diTemplate(LeanDataMode mode) {
  final b = StringBuffer('\n');
  if (mode.hasLocal) {
    b.write(r'''
  sl.registerLazySingleton<__Name__LocalDataSource>(
    () => __Name__LocalDataSourceImpl(sl()),
  );
''');
  }
  if (mode.hasRemote) {
    b.write(r'''
  sl.registerLazySingleton<__Name__RemoteDataSource>(
    () => __Name__RemoteDataSourceImpl(sl()),
  );
''');
  }
  final repoArgs = mode == LeanDataMode.both ? 'sl(), sl()' : 'sl()';
  b.write('''
  sl.registerLazySingleton<__Name__Repository>(
    () => __Name__RepositoryImpl($repoArgs),
  );
''');
  b.write(r'''
  sl.registerLazySingleton(() => Get__Name__List(sl()));
  sl.registerLazySingleton(() => Add__Name__(sl()));
  sl.registerLazySingleton(() => Update__Name__(sl()));
  sl.registerLazySingleton(() => Delete__Name__(sl()));
  sl.registerFactory(
    () => __Name__Bloc(
      getList: sl(),
      addItem: sl(),
      updateItem: sl(),
      deleteItem: sl(),
    ),
  );
''');
  return b.toString();
}

String diImportsTemplate(LeanDataMode mode) {
  const f = '../../features/__snake__';
  final b = StringBuffer();
  if (mode.hasLocal) {
    b.write("import '$f/data/datasources/__snake___local_datasource.dart';\n");
  }
  if (mode.hasRemote) {
    b.write("import '$f/data/datasources/__snake___remote_datasource.dart';\n");
  }
  b.write('''
import '$f/data/repositories/__snake___repository_impl.dart';
import '$f/domain/repositories/__snake___repository.dart';
import '$f/domain/usecases/__snake___usecases.dart';
import '$f/presentation/bloc/__snake___bloc.dart';
''');
  return b.toString();
}

const blocTestTemplate = r'''
import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:__package__/core/error/failures.dart';
import 'package:__package__/features/__snake__/domain/entities/__snake___entity.dart';
import 'package:__package__/features/__snake__/domain/usecases/__snake___usecases.dart';
import 'package:__package__/features/__snake__/presentation/bloc/__snake___bloc.dart';
import 'package:__package__/features/__snake__/presentation/bloc/event/__snake___event.dart';
import 'package:__package__/features/__snake__/presentation/bloc/state/__snake___state.dart';

class MockGetList extends Mock implements Get__Name__List {}

class MockAdd extends Mock implements Add__Name__ {}

class MockUpdate extends Mock implements Update__Name__ {}

class MockDelete extends Mock implements Delete__Name__ {}

void main() {
  late MockGetList getList;
  late MockAdd addItem;
  late MockUpdate updateItem;
  late MockDelete deleteItem;

  final item = __Name__Entity(id: 1, name: 'Test', createdAt: DateTime(2026));

  setUpAll(() => registerFallbackValue(item));

  setUp(() {
    getList = MockGetList();
    addItem = MockAdd();
    updateItem = MockUpdate();
    deleteItem = MockDelete();
  });

  __Name__Bloc buildBloc() => __Name__Bloc(
        getList: getList,
        addItem: addItem,
        updateItem: updateItem,
        deleteItem: deleteItem,
      );

  blocTest<__Name__Bloc, __Name__State>(
    'load: emits [Loading, Loaded] when data comes back',
    build: () {
      when(() => getList(any())).thenAnswer((_) async => Right([item]));
      return buildBloc();
    },
    act: (bloc) => bloc.add(const Load__Name__List()),
    expect: () => [const __Name__Loading(), __Name__Loaded([item], null)],
  );

  blocTest<__Name__Bloc, __Name__State>(
    'load: emits [Loading, Error] when it fails',
    build: () {
      when(() => getList(any()))
          .thenAnswer((_) async => const Left(CacheFailure('Could not load')));
      return buildBloc();
    },
    act: (bloc) => bloc.add(const Load__Name__List()),
    expect: () => [const __Name__Loading(), const __Name__Error('Could not load')],
  );

  blocTest<__Name__Bloc, __Name__State>(
    'save: adds the item, then reloads the list',
    build: () {
      when(() => addItem(any())).thenAnswer((_) async => const Right(null));
      when(() => getList(any())).thenAnswer((_) async => Right([item]));
      return buildBloc();
    },
    act: (bloc) => bloc.add(const Save__Name__Pressed('Test')),
    expect: () => [const __Name__Loading(), __Name__Loaded([item], null)],
    verify: (_) => verify(() => addItem(any())).called(1),
  );

  blocTest<__Name__Bloc, __Name__State>(
    'delete: deletes, then reloads the list',
    build: () {
      when(() => deleteItem(any())).thenAnswer((_) async => const Right(null));
      when(() => getList(any())).thenAnswer((_) async => const Right([]));
      return buildBloc();
    },
    act: (bloc) => bloc.add(const Delete__Name__Pressed(1)),
    expect: () => [const __Name__Loading(), const __Name__Loaded([], null)],
    verify: (_) => verify(() => deleteItem(1)).called(1),
  );
}
''';
