abstract class LeanISSLCreator {
  Future<void> create();
}

abstract class LeanIDirectoryCreator {
  Future<bool> createDirectories();
  String get libPath;
}

abstract class LeanIFileCreator {
  Future<void> createNecessaryFiles();
}
