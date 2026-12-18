/// Name helpers for the Lean generators.
///
/// `member_list`, `MemberList` and `member list` all become:
///   snake  -> member_list   (files, table)
///   pascal -> MemberList    (classes)
///   camel  -> memberList    (variables, url constant)
///   title  -> Member List   (app bar)
class LeanNames {
  LeanNames(String raw) : snake = _toSnake(raw);

  final String snake;

  bool get isValid =>
      snake.isNotEmpty &&
      RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(snake) &&
      !_reserved.contains(snake);

  List<String> get _parts => snake.split('_').where((p) => p.isNotEmpty).toList();

  String get pascal => _parts.map(_capitalize).join();

  String get camel {
    final p = pascal;
    return p.isEmpty ? p : p[0].toLowerCase() + p.substring(1);
  }

  String get title => _parts.map(_capitalize).join(' ');

  /// Replaces the placeholders used in the templates.
  String apply(String template, {String packageName = ''}) {
    return template
        .replaceAll('__Name__', pascal)
        .replaceAll('__name__', camel)
        .replaceAll('__snake__', snake)
        .replaceAll('__title__', title)
        .replaceAll('__package__', packageName);
  }

  static String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  static String _toSnake(String raw) {
    return raw
        .trim()
        .replaceAllMapped(
          RegExp(r'([a-z0-9])([A-Z])'),
          (m) => '${m[1]}_${m[2]}',
        )
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
        .toLowerCase()
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
  }

  static const _reserved = {
    'abstract', 'as', 'assert', 'async', 'await', 'break', 'case', 'catch',
    'class', 'const', 'continue', 'default', 'do', 'else', 'enum', 'export',
    'extends', 'false', 'final', 'finally', 'for', 'if', 'import', 'in', 'is',
    'new', 'null', 'return', 'super', 'switch', 'this', 'throw', 'true', 'try',
    'var', 'void', 'while', 'with', 'core', 'test', 'order', 'group', 'table',
  };
}
