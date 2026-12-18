import 'dart:io';

import 'package:ssl_cli/utils/enum.dart';
import 'package:ssl_cli/utils/extension.dart';
import 'package:ssl_cli/utils/lean_file_edit.dart';
import 'package:ssl_cli/utils/lean_names.dart';

import '../lean_i_creators.dart';
import 'lean_core_templates.dart';

class LeanImplFileCreator implements LeanIFileCreator {
  LeanImplFileCreator(this.directoryCreator, this.projectName);

  final LeanIDirectoryCreator directoryCreator;
  final String projectName;

  @override
  Future<void> createNecessaryFiles() async {
    final lib = directoryCreator.libPath;
    final appTitle = LeanNames(projectName).title;
    String fill(String t) => t.replaceAll('__app_title__', appTitle);

    print('Creating core files...');
    // main.dart is replaced: the default counter app is not needed.
    LeanFileEdit.write('$lib/main.dart', fill(leanMain), overwrite: true);
    LeanFileEdit.write('$lib/core/di/service_locator.dart', leanServiceLocator);
    LeanFileEdit.write('$lib/core/error/exceptions.dart', leanExceptions);
    LeanFileEdit.write('$lib/core/error/failures.dart', leanFailures);
    LeanFileEdit.write(
      '$lib/core/error/handle_exception.dart',
      leanHandleException,
    );
    LeanFileEdit.write('$lib/core/usecase/usecase.dart', leanUseCase);
    LeanFileEdit.write('$lib/core/network/api_urls.dart', leanApiUrls);
    LeanFileEdit.write('$lib/core/network/api_client.dart', leanApiClient);
    LeanFileEdit.write('$lib/core/database/app_database.dart', leanAppDatabase);
    LeanFileEdit.write('$lib/core/utils/validators.dart', leanValidators);
    LeanFileEdit.write(
      '$lib/core/navigation/navigator_key.dart',
      leanNavigatorKey,
    );

    // Replace README only if it is still the default Flutter one.
    final readme = File('README.md');
    final isDefault = !readme.existsSync() ||
        readme.readAsStringSync().contains('A new Flutter project');
    if (isDefault) {
      LeanFileEdit.write('README.md', fill(leanReadme), overwrite: true);
    }

    // The default counter test fails once main.dart changes.
    final counterTest = File('test/widget_test.dart');
    if (counterTest.existsSync() &&
        counterTest.readAsStringSync().contains('Counter increments')) {
      counterTest.deleteSync();
      print('  removed: test/widget_test.dart (default counter test)');
    }

    '\nLean Clean Architecture is ready.'.printWithColor(
      status: PrintType.success,
    );
    print('Next: ssl_cli module <feature_name>   (choose 4 = Lean)');
  }
}
