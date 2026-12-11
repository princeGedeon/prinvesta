import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';

/// Lecture OOXML en mémoire. Aucun VBA, formule ou lien externe n'est exécuté.
class XlsxReader {
  XlsxReader(Uint8List bytes) {
    if (bytes.length > 20 * 1024 * 1024) {
      throw const FormatException('Le classeur dépasse 20 Mo.');
    }
    final archive = ZipDecoder().decodeBytes(bytes, verify: true);
    if (archive.files.length > 4000 ||
        archive.files.fold<int>(0, (s, f) => s + f.size) > 100 * 1024 * 1024) {
      throw const FormatException(
        'Classeur trop volumineux une fois décompressé.',
      );
    }
    _files = {for (final file in archive.files) file.name: file};
    final shared = _files['xl/sharedStrings.xml'];
    if (shared != null) {
      _strings = _xml('xl/sharedStrings.xml')
          .findAllElements('si')
          .map((si) => si.findAllElements('t').map((t) => t.innerText).join())
          .toList();
    }
    final workbook = _xml('xl/workbook.xml');
    uses1904 = workbook
        .findAllElements('workbookPr')
        .any((e) => ['1', 'true'].contains(e.getAttribute('date1904')));
    final relationships = {
      for (final r in _xml(
        'xl/_rels/workbook.xml.rels',
      ).findAllElements('Relationship'))
        r.getAttribute('Id'): r.getAttribute('Target')!,
    };
    for (final sheet in workbook.findAllElements('sheet')) {
      final id = sheet.attributes.firstWhere((a) => a.name.local == 'id').value;
      final target = relationships[id]!;
      final path = target.startsWith('/')
          ? target.substring(1)
          : p.posix.normalize(p.posix.join('xl', target));
      _sheetPaths[sheet.getAttribute('name')!] = path;
    }
  }
  late final Map<String, ArchiveFile> _files;
  final _sheetPaths = <String, String>{};
  final _cache = <String, Map<String, String>>{};
  List<String> _strings = [];
  bool uses1904 = false;
  Iterable<String> get sheetNames => _sheetPaths.keys;
  XmlDocument _xml(String path) {
    final file = _files[path];
    if (file == null) {
      throw FormatException('Élément du classeur manquant : $path.');
    }
    final content = utf8.decode(file.content as List<int>);
    if (content.contains('<!DOCTYPE') || content.contains('<!ENTITY')) {
      throw const FormatException(
        'Les déclarations XML externes ne sont pas autorisées.',
      );
    }
    return XmlDocument.parse(content);
  }

  Map<String, String> sheet(String name) => _cache.putIfAbsent(name, () {
    final path = _sheetPaths[name];
    if (path == null) throw FormatException('Feuille manquante : $name.');
    return {
      for (final cell in _xml(path).findAllElements('c'))
        cell.getAttribute('r')!: _value(cell),
    };
  });
  String _value(XmlElement cell) {
    final raw = cell.getElement('v')?.innerText ?? '';
    if (cell.getAttribute('t') == 'e') return '';
    if (cell.getAttribute('t') == 's') return _strings[int.parse(raw)];
    if (cell.getAttribute('t') == 'inlineStr') {
      return cell.findAllElements('t').map((e) => e.innerText).join();
    }
    return raw;
  }

  List<Map<String, String>> table(String name, String sheetName) {
    XmlElement? table;
    for (final path in _files.keys.where(
      (e) => e.startsWith('xl/tables/') && e.endsWith('.xml'),
    )) {
      final element = _xml(path).rootElement;
      if (element.getAttribute('name') == name ||
          element.getAttribute('displayName') == name) {
        table = element;
        break;
      }
    }
    if (table == null) throw FormatException('Tableau manquant : $name.');
    final bounds = table.getAttribute('ref')!.split(':');
    final first = RegExp(r'^([A-Z]+)(\d+)$').firstMatch(bounds.first)!;
    final last = RegExp(r'^([A-Z]+)(\d+)$').firstMatch(bounds.last)!;
    final headers = table
        .findAllElements('tableColumn')
        .map((e) => e.getAttribute('name')!)
        .toList();
    final startCol = columnIndex(first.group(1)!);
    final cells = sheet(sheetName);
    final rows = <Map<String, String>>[];
    for (
      var r = int.parse(first.group(2)!) + 1;
      r <= int.parse(last.group(2)!);
      r++
    ) {
      rows.add({
        for (var c = 0; c < headers.length; c++)
          headers[c]: cells['${columnName(startCol + c)}$r'] ?? '',
      });
    }
    return rows;
  }

  DateTime? date(String? value) {
    if (value == null || value.isEmpty) return null;
    final numeric = double.tryParse(value);
    if (numeric != null) {
      if (numeric < 1 || numeric > 150000) return null;
      return (uses1904 ? DateTime(1904) : DateTime(1899, 12, 30)).add(
        Duration(milliseconds: (numeric * 86400000).round()),
      );
    }
    return DateTime.tryParse(value);
  }

  static int columnIndex(String name) =>
      name.codeUnits.fold(0, (s, c) => s * 26 + c - 64);
  static String columnName(int index) {
    var name = '';
    while (index > 0) {
      index--;
      name = String.fromCharCode(65 + index % 26) + name;
      index ~/= 26;
    }
    return name;
  }
}
