abstract class LeanModuleISSLCreator {
  Future<void> create();
}

abstract class LeanModuleIDirectoryCreator {
  Future<bool> createDirectories();
  String get featurePath;
}

abstract class LeanModuleIFileCreator {
  Future<void> createNecessaryFiles();
}
