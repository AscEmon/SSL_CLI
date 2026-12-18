import 'dart:io';
import 'package:args/args.dart';
import 'package:ssl_cli/src/command/config_command.dart';
import 'package:ssl_cli/src/command/build_flavor_command.dart';
import 'package:ssl_cli/utils/setup_flavor.dart';
import 'package:ssl_cli/utils/extension.dart';
import '../utils/doc_generation.dart';
import '../utils/enum.dart';
import '../utils/mixin/sent_apk_telegram_mixin.dart';
import 'command/asset_generation_command.dart';
import 'command/create_command.dart';
import 'command/help_command.dart';
import 'command/i_command.dart';
import 'lean_module_creators/file/lean_module_templates.dart';

class SSLCommandRunner with SentApkTelegramMixin {
  Future<void> run(List<String> arguments) async {
    final argParser = ArgParser();

    _setupArgParser(argParser);

    final res = argParser.parse(arguments);

    try {
      if (res.command != null && res.command!.name != null) {
        ICommand? command;
        switch (res.command!.name) {
          case 'create':
            command = _handleCreateCommand(arguments);
            break;
          case 'module':
            command = _handleModuleCommand(arguments);
            break;
          case 'setup':
            if (res.command!.arguments.first == "--flavor") {
              _handleSetupCommand();
            }
            break;
          case 'build':
          case 'clean':
          case 'pub':
          case 'run':
            command = _handleBuildCommand(res.arguments);
            break;
          case 'generate':
            command = await _handleGenerateCommand(arguments);
            break;
          case 'sent':
            if (res.command!.arguments.first == "--apk") {
              _handleSentCommand();
            }
            break;
          case 'override':
            if (res.command!.arguments.isNotEmpty &&
                res.command!.arguments.first == "--config.json") {
              command = _handleOverrideCommand();
            }
            break;
          case 'help':
            command = HelpCommand();
            break;
          default:
            _errorAndExit(res.command!.name);
            break;
        }

        command?.execute();
      } else {
        _errorAndExit();
      }
    } catch (e) {
      print(e);
      _errorAndExit();
    }
  }

  void _setupArgParser(ArgParser argParser) {
    argParser
      ..addCommand('create')
      ..addCommand('module')
      ..addCommand('generate')
      ..addCommand('build')
      ..addCommand('clean')
      ..addCommand('pub')
      ..addCommand('run')
      ..addCommand('setup')
      ..addCommand("sent")
      ..addCommand('override')
      ..addFlag('flavor', negatable: false, help: 'Enable flavor')
      ..addFlag('apk', negatable: false, help: 'Sent Apk to telegram group.')
      ..addFlag(
        't',
        negatable: false,
        help: 'Sent Apk to telegram group automatically.',
      )
      ..addFlag('DEV', negatable: false, help: 'Enable DEV mode')
      ..addFlag('LIVE', negatable: false, help: 'Enable LIVE mode')
      ..addFlag('STAGE', negatable: false, help: 'Enable STAGE mode')
      ..addFlag('LOCAL', negatable: false, help: 'Enable LOCAL mode');
    argParser
        .addCommand('help')
        .addFlag(
          'all',
          negatable: false,
          help: 'Show all available commands and options',
        );
  }

  ICommand? _handleCreateCommand(List<String> arguments) {
    final projectName = arguments[1];
    final isWelcome = welcomeBoard();
    if (isWelcome) {
      final String? patternCheck = formatBoard();
      if (patternCheck != null) {
        String? stateManagement;

        // If clean architecture is selected, ask for state management
        if (patternCheck == "4") {
          stateManagement = stateManagementBoard();
          if (stateManagement == null) {
            exit(0);
          }
        }

        return CreateCommand(
          projectName: projectName,
          patternNumber: patternCheck,
          stateManagement: stateManagement,
        );
      }
    } else {
      exit(0);
    }
    return null;
  }

  ICommand? _handleModuleCommand(List<String> arguments) {
    final String? modulePattern = formatModuleBoard();
    if (modulePattern != null) {
      String? stateManagement;

      // If clean architecture is selected, ask for state management
      if (modulePattern == "3") {
        stateManagement = stateManagementBoard();
        if (stateManagement == null) {
          return null;
        }
      }

      // Lean Clean Architecture: ask where the data comes from
      LeanDataMode? dataMode;
      if (modulePattern == "4") {
        dataMode = LeanDataMode.fromAnswer(dataSourceBoard());
        if (dataMode == null) {
          "Please enter 1, 2 or 3.".printWithColor(status: PrintType.error);
          return null;
        }
      }

      return CreateCommand(
        moduleName: arguments.last,
        modulePattern: modulePattern,
        stateManagement: stateManagement,
        dataMode: dataMode,
      );
    }
    return null;
  }

  void _handleSetupCommand() {
    final appBuildGradleEdit = SetupFlavor();
    appBuildGradleEdit.appBuildGradleEditFunc();
    appBuildGradleEdit.createConfigFile();
    appBuildGradleEdit.mainEdit();
  }

  ICommand? _handleBuildCommand(List<String> arguments) {
    return BuildFlavorCommand(arguments: arguments);
  }

  void _handleSentCommand() {
    sentApkTelegramFunc();
  }

  Future<ICommand?> _handleGenerateCommand(List<String> arguments) async {
    final assetName = arguments[1];
    if (assetName == "k_assets.dart") {
      // Check if --t flag is present for theme-based generation
      final isThemeBased = arguments.contains('--t');
      return AssetGenerationCommand(isThemeBased: isThemeBased);
    } else if (assetName == "build_runner") {
      await _runBuildRunner();
      return null;
    } else if (assetName == "build_runner_watch") {
      await _runBuildRunnerWatch();
      return null;
    } else if (assetName.isValidFilePath()) {
      DocGenerator docGen = DocGenerator();
      docGen.generateDocs(arguments[1]);
    } else {
      "Wrong Command, please use ssl_cli help --all".printWithColor(
        status: PrintType.warning,
      );
      exit(0);
    }
    return null;
  }

  Future<void> _runBuildRunner() async {
    print('Running build_runner...');
    try {
      final process = await Process.start(
        'flutter',
        [
          'pub',
          'run',
          'build_runner',
          'build',
          '--delete-conflicting-outputs',
        ],
        runInShell: true,
      );

      // Stream stdout and stderr in real-time and wait for completion
      await Future.wait([
        process.stdout.transform(SystemEncoding().decoder).forEach((data) {
          stdout.write(data);
        }),
        process.stderr.transform(SystemEncoding().decoder).forEach((data) {
          stderr.write(data);
        }),
      ]);

      final exitCode = await process.exitCode;

      if (exitCode == 0) {
        "Build runner completed successfully!".printWithColor(
          status: PrintType.success,
        );
      } else {
        "Build runner failed with exit code: $exitCode".printWithColor(
          status: PrintType.error,
        );
      }
    } catch (e) {
      "Error running build_runner: $e".printWithColor(status: PrintType.error);
    }
  }

  Future<void> _runBuildRunnerWatch() async {
    print('Running build_runner in watch mode...');
    print('Press Ctrl+C to stop watching.');
    try {
      final process = await Process.start(
        'dart',
        [
          'run',
          'build_runner',
          'watch',
          '--delete-conflicting-outputs',
        ],
        runInShell: true,
      );

      // Stream stdout and stderr in real-time
      process.stdout.transform(SystemEncoding().decoder).listen((data) {
        stdout.write(data);
      });

      process.stderr.transform(SystemEncoding().decoder).listen((data) {
        stderr.write(data);
      });

      // Wait for the process to exit (when user presses Ctrl+C)
      final exitCode = await process.exitCode;

      if (exitCode == 0) {
        "Build runner watch stopped.".printWithColor(
          status: PrintType.success,
        );
      } else {
        "Build runner watch stopped with exit code: $exitCode".printWithColor(
          status: PrintType.warning,
        );
      }
    } catch (e) {
      "Error running build_runner watch: $e".printWithColor(
        status: PrintType.error,
      );
    }
  }

  void _errorAndExit([String? command]) {
    stderr.writeln('Command not available!');
    stderr.writeln('try ssl_cli help --all to check all available commands.');
    exit(2);
  }

  ICommand _handleOverrideCommand() {
    return ConfigCommand(isOverride: true);
  }
}

bool welcomeBoard() {
  String content = '''
+---------------------------------------------------+
|           Welcome to the SSL CLI!                 |
+---------------------------------------------------+
|        Do you want to continue? [y/n]             |
+---------------------------------------------------+\n''';

  stderr.write(content);

  final answer = stdin.readLineSync();
  final validator =
      answer?.toLowerCase() == 'y' || answer?.toLowerCase() == 'yes';

  return answer != null && validator;
}

String? formatBoard() {
  String content = '''
     Please Enter Your Pattern 
     1 for Mvc (deprecated)
     2 for Repository
     3 for Bloc Pattern 
     4 for Clean Architecture (recommended)    
     5 for Lean Clean Architecture + Bloc (small apps, tests, exams)
\n''';

  stderr.write(content);

  final answer = stdin.readLineSync();

  return answer;
}

String? formatModuleBoard() {
  String content = '''
     Please select module pattern
     1 for Bloc pattern 
     2 for Others
     3 for Clean Architecture
     4 for Lean Clean Architecture + Bloc (project made with option 5)
\n''';

  stderr.write(content);

  final answer = stdin.readLineSync();

  return answer;
}

String? stateManagementBoard() {
  String content = '''
     Please select state management
     1 for Riverpod 
     2 for Bloc
\n''';

  stderr.write(content);

  final answer = stdin.readLineSync();

  return answer;
}

String? dataSourceBoard() {
  String content = '''
     Where does the data come from?
     1 for Local only (sqflite)
     2 for Remote only (API with dio)
     3 for Remote + offline copy (API + sqflite)
\n''';

  stderr.write(content);

  final answer = stdin.readLineSync();

  return answer;
}
