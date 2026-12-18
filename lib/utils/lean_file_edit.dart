import 'dart:io';

/// Small text edits used by the Lean generators (no marker comments needed).
class LeanFileEdit {
  /// Adds [text] right after the last `import` line.
  static bool insertAfterLastImport(String path, String text) {
    return _edit(path, text, (lines) {
      final i = lines.lastIndexWhere((l) => l.startsWith('import '));
      return i == -1 ? 0 : i + 1;
    });
  }

  /// Adds [text] just above the last line that is only `}`
  /// (end of the last function or class in the file).
  static bool insertBeforeLastClosingBrace(String path, String text) {
    return _edit(path, text, (lines) {
      final i = lines.lastIndexWhere((l) => l.trim() == '}');
      return i;
    });
  }

  /// Adds [text] as new items of the list that starts on the line containing
  /// [listStart] (e.g. `_tables = [`). Works for `[];` and multi-line lists.
  static bool insertIntoList(String path, String listStart, String text) {
    final file = File(path);
    if (!file.existsSync()) return false;
    final content = file.readAsStringSync();
    if (content.contains(text.trim())) return true;
    final lines = content.split('\n');
    final start = lines.indexWhere((l) => l.contains(listStart));
    if (start == -1) return false;

    if (lines[start].trimRight().endsWith('[];')) {
      final indent = lines[start].substring(
        0,
        lines[start].length - lines[start].trimLeft().length,
      );
      lines[start] = lines[start].replaceFirst('[];', '[');
      lines.insert(start + 1, '${text.trimRight()}\n$indent];');
    } else {
      final end = lines.indexWhere((l) => l.trim() == '];', start);
      if (end == -1) return false;
      lines.insert(end, text.trimRight());
    }
    file.writeAsStringSync(lines.join('\n'));
    return true;
  }

  /// Replaces the first line containing [find] with [newLine].
  static bool replaceLine(String path, String find, String newLine) {
    final file = File(path);
    if (!file.existsSync()) return false;
    final lines = file.readAsLinesSync();
    final i = lines.indexWhere((l) => l.contains(find));
    if (i == -1) return false;
    lines[i] = newLine;
    file.writeAsStringSync('${lines.join('\n')}\n');
    return true;
  }

  /// Removes a top-level class: from the line starting with [classStart]
  /// to the next line that is only `}`.
  static void removeTopLevelClass(String path, String classStart) {
    final file = File(path);
    if (!file.existsSync()) return;
    final lines = file.readAsLinesSync();
    final start = lines.indexWhere((l) => l.startsWith(classStart));
    if (start == -1) return;
    final end = lines.indexWhere((l) => l == '}', start);
    if (end == -1) return;
    var from = start;
    if (from > 0 && lines[from - 1].trim().isEmpty) from--;
    lines.removeRange(from, end + 1);
    file.writeAsStringSync('${lines.join('\n')}\n');
  }

  static bool _edit(
    String path,
    String text,
    int Function(List<String> lines) indexOf,
  ) {
    final file = File(path);
    if (!file.existsSync()) return false;
    final content = file.readAsStringSync();
    if (content.contains(text.trim())) return true;
    final lines = content.split('\n');
    final i = indexOf(lines);
    if (i < 0) return false;
    lines.insert(i, text.endsWith('\n') ? text.substring(0, text.length - 1) : text);
    file.writeAsStringSync(lines.join('\n'));
    return true;
  }

  /// Reads `name:` from pubspec.yaml in the current directory.
  static String packageName() {
    final file = File('pubspec.yaml');
    if (!file.existsSync()) return 'app';
    for (final line in file.readAsLinesSync()) {
      final match = RegExp(r'^name:\s*([A-Za-z0-9_]+)').firstMatch(line);
      if (match != null) return match.group(1)!;
    }
    return 'app';
  }

  /// Writes [content] to [path], creating folders. Skips existing files
  /// unless [overwrite] is true. Returns true if written.
  static bool write(String path, String content, {bool overwrite = false}) {
    final file = File(path);
    if (file.existsSync() && !overwrite) {
      print('  skip (exists): $path');
      return false;
    }
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(content);
    print('  created: $path');
    return true;
  }
}
