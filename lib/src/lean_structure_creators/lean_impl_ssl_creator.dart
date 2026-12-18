import 'package:ssl_cli/utils/enum.dart';
import 'package:ssl_cli/utils/extension.dart';

import 'lean_i_creators.dart';

/// `ssl_cli create <name>` -> option 5: Lean Clean Architecture + Bloc.
class LeanImplSSLCreator implements LeanISSLCreator {
  LeanImplSSLCreator({
    required this.directoryCreator,
    required this.fileCreator,
  });

  final LeanIDirectoryCreator directoryCreator;
  final LeanIFileCreator fileCreator;

  @override
  Future<void> create() async {
    final ok = await directoryCreator.createDirectories();
    if (!ok) {
      'File creation cancelled!'.printWithColor(status: PrintType.error);
      return;
    }
    await fileCreator.createNecessaryFiles();
  }
}
