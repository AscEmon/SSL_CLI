import 'dart:io';

import 'package:ssl_cli/utils/enum.dart';
import 'package:ssl_cli/utils/extension.dart';

import '../lean_i_creators.dart';

class LeanImplDirectoryCreator implements LeanIDirectoryCreator {
  LeanImplDirectoryCreator(this.projectName);

  final String projectName;

  @override
  String get libPath => Directory('lib').absolute.path;

  @override
  Future<bool> createDirectories() async {
    try {
      if (!File('pubspec.yaml').existsSync()) {
        'pubspec.yaml not found. Run this inside a Flutter project '
                '(flutter create $projectName && cd $projectName).'
            .printWithColor(status: PrintType.error);
        return false;
      }

      print('Creating Lean Clean Architecture folders...');
      for (final dir in [
        'lib/core/di',
        'lib/core/error',
        'lib/core/usecase',
        'lib/core/network',
        'lib/core/navigation',
        'lib/core/database',
        'lib/core/utils',
        'lib/features',
        'test/features',
      ]) {
        await Directory(dir).create(recursive: true);
      }

      _addPackages();
      return true;
    } catch (e, s) {
      stderr.writeln(e);
      stderr.writeln(s);
      return false;
    }
  }

  /// `flutter pub add` picks versions that fit the installed Flutter SDK.
  void _addPackages() {
    const packages = [
      'flutter_bloc',
      'equatable',
      'dartz',
      'get_it',
      'dio',
      'sqflite',
      'path',
    ];
    const devPackages = ['bloc_test', 'mocktail'];

    print('Adding packages: ${packages.join(', ')}');
    final main = Process.runSync(
      'flutter',
      ['pub', 'add', ...packages],
      runInShell: true,
    );
    print('Adding dev packages: ${devPackages.join(', ')}');
    final dev = Process.runSync(
      'flutter',
      ['pub', 'add', '--dev', ...devPackages],
      runInShell: true,
    );

    if (main.exitCode != 0 || dev.exitCode != 0) {
      stderr.writeln(main.stderr);
      stderr.writeln(dev.stderr);
      'Could not add packages automatically (no internet?). Run manually:\n'
              '  flutter pub add ${packages.join(' ')}\n'
              '  flutter pub add --dev ${devPackages.join(' ')}'
          .printWithColor(status: PrintType.warning);
    } else {
      'Packages added.'.printWithColor(status: PrintType.success);
    }
  }
}
