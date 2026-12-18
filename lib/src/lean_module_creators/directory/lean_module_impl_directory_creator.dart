import 'dart:io';

import 'package:ssl_cli/utils/enum.dart';
import 'package:ssl_cli/utils/extension.dart';
import 'package:ssl_cli/utils/lean_names.dart';

import '../file/lean_module_templates.dart';
import '../lean_module_i_creators.dart';

class LeanModuleImplDirectoryCreator implements LeanModuleIDirectoryCreator {
  LeanModuleImplDirectoryCreator(this.names, this.mode);

  final LeanNames names;
  final LeanDataMode mode;

  @override
  String get featurePath =>
      Directory('lib/features/${names.snake}').absolute.path;

  @override
  Future<bool> createDirectories() async {
    if (!names.isValid) {
      'Invalid module name "${names.snake}". Use letters, numbers and _ '
              '(e.g. members, loan_application). Dart keywords are not allowed.'
          .printWithColor(status: PrintType.error);
      return false;
    }
    if (!File('lib/core/di/service_locator.dart').existsSync() ||
        !File('lib/core/di/service_locator.dart')
            .readAsStringSync()
            .contains('Future<void> initDependencies()')) {
      'Lean core not found. First run: ssl_cli create <project> and choose 5.'
          .printWithColor(status: PrintType.error);
      return false;
    }
    if (Directory(featurePath).existsSync()) {
      'Feature "${names.snake}" already exists. Choose another name.'
          .printWithColor(status: PrintType.error);
      return false;
    }

    try {
      print('Creating feature: ${names.snake}');
      for (final dir in [
        'domain/entities',
        'domain/repositories',
        'domain/usecases',
        'data/models',
        'data/datasources',
        'data/repositories',
        'presentation/bloc/event',
        'presentation/bloc/state',
        'presentation/pages',
      ]) {
        await Directory('$featurePath/$dir').create(recursive: true);
      }
      await Directory('test/features/${names.snake}').create(recursive: true);
      return true;
    } catch (e, s) {
      stderr.writeln(e);
      stderr.writeln(s);
      return false;
    }
  }
}
