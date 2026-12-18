import 'package:ssl_cli/utils/enum.dart';
import 'package:ssl_cli/utils/extension.dart';

import 'lean_module_i_creators.dart';

/// `ssl_cli module <name>` -> option 4: Lean feature module.
class LeanModuleImplSSLCreator implements LeanModuleISSLCreator {
  LeanModuleImplSSLCreator({
    required this.directoryCreator,
    required this.fileCreator,
  });

  final LeanModuleIDirectoryCreator directoryCreator;
  final LeanModuleIFileCreator fileCreator;

  @override
  Future<void> create() async {
    final ok = await directoryCreator.createDirectories();
    if (!ok) {
      'Module creation cancelled!'.printWithColor(status: PrintType.error);
      return;
    }
    await fileCreator.createNecessaryFiles();
  }
}
