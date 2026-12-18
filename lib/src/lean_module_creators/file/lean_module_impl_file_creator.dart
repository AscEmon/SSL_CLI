import 'package:ssl_cli/utils/enum.dart';
import 'package:ssl_cli/utils/extension.dart';
import 'package:ssl_cli/utils/lean_file_edit.dart';
import 'package:ssl_cli/utils/lean_names.dart';

import '../lean_module_i_creators.dart';
import 'lean_module_templates.dart';

class LeanModuleImplFileCreator implements LeanModuleIFileCreator {
  LeanModuleImplFileCreator(this.directoryCreator, this.names, this.mode);

  final LeanModuleIDirectoryCreator directoryCreator;
  final LeanNames names;
  final LeanDataMode mode;

  @override
  Future<void> createNecessaryFiles() async {
    final f = directoryCreator.featurePath;
    final s = names.snake;
    final package = LeanFileEdit.packageName();
    String fill(String t) => names.apply(t, packageName: package);
    void write(String path, String template) =>
        LeanFileEdit.write(path, fill(template));

    // Domain
    write('$f/domain/entities/${s}_entity.dart', entityTemplate);
    write('$f/domain/repositories/${s}_repository.dart', repositoryTemplate);
    write('$f/domain/usecases/${s}_usecases.dart', useCasesTemplate);

    // Data
    write('$f/data/models/${s}_model.dart', modelTemplate(mode));
    if (mode.hasLocal) {
      write(
        '$f/data/datasources/${s}_local_datasource.dart',
        localDataSourceTemplate(mode),
      );
    }
    if (mode.hasRemote) {
      write(
        '$f/data/datasources/${s}_remote_datasource.dart',
        remoteDataSourceTemplate,
      );
    }
    write(
      '$f/data/repositories/${s}_repository_impl.dart',
      repositoryImplTemplate(mode),
    );

    // Presentation
    write('$f/presentation/bloc/event/${s}_event.dart', eventTemplate);
    write('$f/presentation/bloc/state/${s}_state.dart', stateTemplate);
    write('$f/presentation/bloc/${s}_bloc.dart', blocTemplate);
    write('$f/presentation/pages/${s}_page.dart', pageTemplate);

    // Test
    write('test/features/$s/${s}_bloc_test.dart', blocTestTemplate);

    _wireUp(fill);

    '\nFeature "$s" is ready (${mode.name}).'
        .printWithColor(status: PrintType.success);
    print('Open it with: const ${names.pascal}Screen()');
    if (mode.hasRemote) {
      print('Set the API in lib/core/network/api_urls.dart '
          '(baseUrl + ${names.camel}) and the JSON keys in ${s}_model.dart.');
    }
    print('Run: flutter analyze && flutter test');
  }

  /// Registers the feature in DI, database, API urls and main.dart.
  void _wireUp(String Function(String) fill) {
    const di = 'lib/core/di/service_locator.dart';
    _report(
      LeanFileEdit.insertAfterLastImport(di, fill(diImportsTemplate(mode))),
      'DI imports',
    );
    _report(
      LeanFileEdit.insertBeforeLastClosingBrace(di, fill(diTemplate(mode))),
      'DI registration',
    );

    if (mode.hasLocal) {
      _report(
        LeanFileEdit.insertIntoList(
          'lib/core/database/app_database.dart',
          '_tables = [',
          fill(tableSqlTemplate),
        ),
        'database table',
      );
    }

    if (mode.hasRemote) {
      _report(
        LeanFileEdit.insertBeforeLastClosingBrace(
          'lib/core/network/api_urls.dart',
          fill(apiUrlTemplate),
        ),
        'API url',
      );
    }

    const main = 'lib/main.dart';
    final replaced = LeanFileEdit.replaceLine(
      main,
      'home: const _StartPage(),',
      '      home: const ${names.pascal}Screen(),',
    );
    if (replaced) {
      LeanFileEdit.insertAfterLastImport(
        main,
        fill("import 'features/__snake__/presentation/pages/__snake___page.dart';\n"),
      );
      LeanFileEdit.removeTopLevelClass(main, 'class _StartPage');
      print('  home screen: ${names.pascal}Screen');
    }
  }

  void _report(bool ok, String what) {
    if (ok) {
      print('  added: $what');
    } else {
      'Could not add $what automatically. Add it by hand.'
          .printWithColor(status: PrintType.warning);
    }
  }
}
