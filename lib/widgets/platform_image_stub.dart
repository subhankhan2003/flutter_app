// Web stub — dart:io File is not available on web.
// This file is used when dart.library.io is not available (i.e., on web).
// We'll never actually call getFile() on web because kIsWeb is checked first,
// but the import must resolve for compilation.

dynamic getFile(String path) {
  throw UnsupportedError('File is not available on web. This should never be called.');
}
