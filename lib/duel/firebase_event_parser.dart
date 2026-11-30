import 'dart:convert';

import 'duel_models.dart';

/// Realtime Database SSE akışını oda anlık görüntüsüne çevirir.
class FirebaseEventParser {
  Map<String, dynamic>? _root;
  String? _event;
  final StringBuffer _data = StringBuffer();

  DuelSnapshot? addLine(String line, {required String code}) {
    if (line.isEmpty) {
      final event = _event;
      final raw = _data.toString();
      _event = null;
      _data.clear();
      return _finish(event, raw, code);
    }
    if (line.startsWith('event:')) {
      _event = line.substring(6).trim();
      return null;
    }
    if (line.startsWith('data:')) {
      _data.write(line.substring(5).trim());
    }
    return null;
  }

  DuelSnapshot? _finish(String? event, String raw, String code) {
    if (event == null ||
        event == 'keep-alive' ||
        raw.isEmpty ||
        raw == 'null') {
      return null;
    }
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return null;
    final path = decoded['path'];
    final data = decoded['data'];
    final location = path is String ? path : '/';
    if (event == 'put' && (location == '/' || location.isEmpty)) {
      if (data == null) {
        _root = null;
        return null;
      }
      _root = _asMap(data);
    } else if (event == 'put' || event == 'patch') {
      _root ??= <String, dynamic>{};
      _writePath(_root!, location, data);
    } else {
      return null;
    }
    final root = _root;
    if (root == null) return null;
    try {
      return snapshotFromFirebase(code, root);
    } on FormatException {
      return null;
    }
  }
}

DuelSnapshot snapshotFromFirebase(String code, Map<String, dynamic> json) {
  final moves = <DuelMove>[];
  final rawMoves = json['moves'];
  if (rawMoves is Map) {
    for (final entry in rawMoves.entries) {
      final value = entry.value;
      if (value is Map) {
        moves.add(
          DuelMove.fromEntry(
            entry.key.toString(),
            Map<String, dynamic>.from(value),
          ),
        );
      }
    }
  }
  moves.sort((a, b) => a.id.compareTo(b.id));
  final messages = <DuelChatMessage>[];
  final rawChat = json['chat'];
  if (rawChat is Map) {
    for (final entry in rawChat.entries) {
      final value = entry.value;
      if (value is Map) {
        messages.add(
          DuelChatMessage.fromEntry(
            entry.key.toString(),
            Map<String, dynamic>.from(value),
          ),
        );
      }
    }
  }
  messages.sort((a, b) => a.id.compareTo(b.id));
  final rematch = <String>{};
  final rawRematch = json['rematch'];
  if (rawRematch is Map) {
    for (final entry in rawRematch.entries) {
      if (entry.value == true) rematch.add(entry.key.toString());
    }
  }
  return DuelSnapshot(
    setup: DuelSetup.fromJson(code, json),
    moves: moves,
    messages: messages,
    rematchIds: rematch,
  );
}

Map<String, dynamic> _asMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  throw const FormatException('Düello kaydı nesne değil.');
}

void _writePath(Map<String, dynamic> root, String path, Object? data) {
  final parts = path.split('/').where((part) => part.isNotEmpty).toList();
  if (parts.isEmpty) return;
  var cursor = root;
  for (var i = 0; i < parts.length - 1; i++) {
    final next = cursor[parts[i]];
    if (next is Map<String, dynamic>) {
      cursor = next;
    } else if (next is Map) {
      final copy = Map<String, dynamic>.from(next);
      cursor[parts[i]] = copy;
      cursor = copy;
    } else {
      final created = <String, dynamic>{};
      cursor[parts[i]] = created;
      cursor = created;
    }
  }
  if (data == null) {
    cursor.remove(parts.last);
  } else if (data is Map) {
    cursor[parts.last] = Map<String, dynamic>.from(data);
  } else {
    cursor[parts.last] = data;
  }
}
