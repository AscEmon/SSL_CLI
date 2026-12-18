
const leanMain = r'''
import 'package:flutter/material.dart';

import 'core/di/service_locator.dart';
import 'core/navigation/navigator_key.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDependencies();
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '__app_title__',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: const _StartPage(),
    );
  }
}

class _StartPage extends StatelessWidget {
  const _StartPage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('Next step: ssl_cli module <feature_name>')),
    );
  }
}
''';

const leanServiceLocator = r'''
import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import '../database/app_database.dart';
import '../network/api_client.dart';

final sl = GetIt.instance;

Future<void> initDependencies() async {
  sl.registerLazySingleton<Dio>(() => Dio());
  sl.registerLazySingleton<ApiClient>(() => ApiClient(sl()));
  sl.registerLazySingleton<AppDatabase>(() => AppDatabase());
}
''';

const leanExceptions = r'''
class AppException implements Exception {
  const AppException(this.message);
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

class ServerException extends AppException {
  const ServerException(super.message);
}

class NetworkException extends AppException {
  const NetworkException(super.message);
}

class CacheException extends AppException {
  const CacheException(super.message);
}
''';

const leanFailures = r'''
import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  const Failure(this.message);
  final String message;

  @override
  List<Object?> get props => [message];
}

class ServerFailure extends Failure {
  const ServerFailure(super.message);
}

class NetworkFailure extends Failure {
  const NetworkFailure(super.message);
}

class CacheFailure extends Failure {
  const CacheFailure(super.message);
}

class UnexpectedFailure extends Failure {
  const UnexpectedFailure(super.message);
}
''';

const leanHandleException = r'''
import 'package:dartz/dartz.dart';

import 'exceptions.dart';
import 'failures.dart';

Future<Either<Failure, T>> handleException<T>(
  Future<T> Function() action,
) async {
  try {
    return Right(await action());
  } on ServerException catch (e) {
    return Left(ServerFailure(e.message));
  } on NetworkException catch (e) {
    return Left(NetworkFailure(e.message));
  } on CacheException catch (e) {
    return Left(CacheFailure(e.message));
  } catch (_) {
    return const Left(UnexpectedFailure('Something went wrong. Please try again.'));
  }
}
''';

const leanUseCase = r'''
import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../error/failures.dart';

abstract class UseCase<T, P> {
  Future<Either<Failure, T>> call(P params);
}

class NoParams extends Equatable {
  const NoParams();

  @override
  List<Object?> get props => [];
}
''';

const leanApiUrls = r'''
class ApiUrls {
  static const baseUrl = 'https://api.example.com';
  static const timeout = Duration(seconds: 20);
}
''';

const leanApiClient = r'''
import 'dart:io';

import 'package:dio/dio.dart';

import '../error/exceptions.dart';
import 'api_urls.dart';

class ApiClient {
  ApiClient(this._dio) {
    _dio.options
      ..baseUrl = ApiUrls.baseUrl
      ..connectTimeout = ApiUrls.timeout
      ..receiveTimeout = ApiUrls.timeout
      ..headers = {'Accept': 'application/json'};
  }

  final Dio _dio;

  void setToken(String? token) {
    if (token == null) {
      _dio.options.headers.remove('Authorization');
    } else {
      _dio.options.headers['Authorization'] = 'Bearer $token';
    }
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _dio.get(path, queryParameters: query));

  Future<dynamic> post(String path, {Object? data}) =>
      _send(() => _dio.post(path, data: data));

  Future<dynamic> put(String path, {Object? data}) =>
      _send(() => _dio.put(path, data: data));

  Future<dynamic> delete(String path) => _send(() => _dio.delete(path));

  Future<dynamic> _send(Future<Response<dynamic>> Function() request) async {
    try {
      final response = await request();
      return response.data;
    } on DioException catch (e) {
      throw _toException(e);
    }
  }

  AppException _toException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return const NetworkException('No internet connection. Please try again.');
      case DioExceptionType.badResponse:
        final code = e.response?.statusCode ?? 0;
        if (code == 401) {
          return const ServerException('Session expired. Please log in again.');
        }
        if (code == 404) return const ServerException('Not found.');
        if (code >= 500) {
          return const ServerException('Server error. Please try again later.');
        }
        return ServerException(
          _serverMessage(e.response?.data) ?? 'Request failed ($code).',
        );
      default:
        if (e.error is SocketException) {
          return const NetworkException('No internet connection. Please try again.');
        }
        return const ServerException('Something went wrong. Please try again.');
    }
  }

  String? _serverMessage(dynamic data) {
    if (data is Map && data['message'] is String) {
      final message = (data['message'] as String).trim();
      if (message.isNotEmpty && message.length <= 120) return message;
    }
    return null;
  }
}
''';

const leanAppDatabase = r'''
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  static const _fileName = 'app.db';
  static const _version = 1;

  static const List<String> _tables = [];

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), _fileName);
    return openDatabase(
      path,
      version: _version,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        for (final sql in _tables) {
          await db.execute(sql);
        }
      },
      onUpgrade: (db, oldVersion, newVersion) async {},
      onOpen: (db) async {
        for (final sql in _tables) {
          await db.execute(sql);
        }
      },
    );
  }

  Future<void> deleteAll() async {
    await _db?.close();
    _db = null;
    await deleteDatabase(join(await getDatabasesPath(), _fileName));
  }
}
''';

const leanValidators = r'''
class Validators {
  static String? required(String? value, {String field = 'This field'}) {
    if (value == null || value.trim().isEmpty) return '$field is required';
    return null;
  }

  static String? phone(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Phone is required';
    if (!RegExp(r'^01[3-9]\d{8}$').hasMatch(v)) {
      return 'Enter a valid phone number (01XXXXXXXXX)';
    }
    return null;
  }

  static String? nid(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'NID is required';
    if (!RegExp(r'^(\d{10}|\d{13}|\d{17})$').hasMatch(v)) {
      return 'NID must be 10, 13 or 17 digits';
    }
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Email is required';
    if (!RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$').hasMatch(v)) {
      return 'Enter a valid email';
    }
    return null;
  }

  static String? amount(String? value) {
    final n = int.tryParse(value?.trim() ?? '');
    if (n == null || n <= 0) return 'Enter an amount above 0';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Password is required';
    if (v.length < 8) return 'Password must be at least 8 characters';
    return null;
  }
}
''';

const leanReadme = r'''
# __app_title__

Flutter app built with **Clean Architecture + BLoC** (generated with `ssl_cli`, Lean option).

## Run

```sh
flutter pub get
flutter run
flutter test
```

Change the API address in `lib/core/network/api_urls.dart` if the app uses an API.

## Architecture

```
UI (Page) --event--> Bloc --> UseCase --> Repository --> DataSource --> API / sqflite
UI (Page) <--state-- Bloc <-- Either<Failure, Data> <-- handleException
```

| Layer | Folder | Job |
|---|---|---|
| Domain | `features/x/domain` | Entities, repository contracts, use cases. No Flutter, no packages for I/O. |
| Data | `features/x/data` | Models (JSON / database row), data sources, repository implementation. |
| Presentation | `features/x/presentation` | Bloc (events, states) and pages. |
| Core | `core/` | DI (get_it), errors, ApiClient (dio), AppDatabase (sqflite), validators, navigatorKey. |

## Decisions

- **Errors:** data sources throw `AppException`s; repositories wrap every call in
  `handleException`, so the UI always gets `Either<Failure, T>` and never crashes.
- **Offline:** the remote + cache option saves the API result in sqflite and shows it
  when there is no internet.
- **State:** all screen state lives in the Bloc. Pages use `StatefulWidget` only to own
  `TextEditingController`s; there is no `setState`.
- **Security:** no secrets in source code; the token goes in `ApiClient.setToken`
  (keep it in `flutter_secure_storage`); local data is deleted on logout
  (`AppDatabase.deleteAll`); SQL uses `?` parameters (no SQL injection).
- **Navigation:** each feature has a `XScreen` widget that creates its own Bloc, so
  opening it is `Navigator.push(context, MaterialPageRoute(builder: (_) => const XScreen()))`
  and the Bloc is closed when the screen is popped. `navigatorKey` is for the rare case
  with no `BuildContext` (e.g. session expired -> login).
- **Tests:** `test/features/...` has Bloc tests with `bloc_test` + `mocktail`.
''';

const leanNavigatorKey = r'''
import 'package:flutter/material.dart';

final navigatorKey = GlobalKey<NavigatorState>();
''';
