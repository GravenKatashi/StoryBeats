// Post-processes extracted PDF text. Does not modify the PDF file on disk.

bool _startsWithLowercaseLatin(String line) {
  final t = line.trimLeft();
  if (t.isEmpty) return false;
  final c = t.codeUnitAt(0);
  return c >= 0x61 && c <= 0x7a; // a-z
}

bool _startsWithContinuationPunct(String line) {
  final t = line.trimLeft();
  if (t.isEmpty) return false;
  switch (t[0]) {
    case '(':
    case '"':
    case "'":
    case '«':
    case '„':
      return true;
    default:
      return false;
  }
}

/// Join [prev] and [next] with a space only when [next] is almost certainly a
/// hard-wrapped continuation of the same sentence, not a new paragraph.
bool _isHardWrappedContinuation(String prev, String next) {
  final p = prev.trimRight();
  if (p.isEmpty) return false;

  // New list item / heading line — keep break.
  final n = next.trimLeft();
  if (n.isEmpty) return false;
  if (RegExp(r'^[-•*·]\s').hasMatch(n)) return false;
  if (RegExp(r'^\d+[.)]\s').hasMatch(n)) return false;

  if (_startsWithLowercaseLatin(next)) return true;
  if (_startsWithContinuationPunct(next)) return true;

  // Line broken before a number mid-sentence: "between 10\nand 20"
  if (RegExp(r'^\d').hasMatch(n)) {
    final last = p[p.length - 1];
    if (last == ',' || last == ';' || last == ':' || last == '(') {
      return true;
    }
    if (!RegExp(r'[.!?]\s*$').hasMatch(p)) return true;
  }

  return false;
}

String _mergeLinesPreservingParagraphs(String s) {
  final rawLines = s.split('\n');
  final paragraphs = <String>[];
  final buf = StringBuffer();

  void flushParagraph() {
    var t = buf.toString().replaceAll(RegExp(r' {2,}'), ' ').trim();
    buf.clear();
    if (t.isNotEmpty) paragraphs.add(t);
  }

  for (final rawLine in rawLines) {
    final line = rawLine.trimRight();
    final trimmed = line.trim();
    if (trimmed.isEmpty) {
      flushParagraph();
      continue;
    }

    if (buf.isEmpty) {
      buf.write(trimmed);
      continue;
    }

    final prev = buf.toString();
    if (_isHardWrappedContinuation(prev, trimmed)) {
      buf.write(' ');
      buf.write(trimmed);
    } else {
      flushParagraph();
      buf.write(trimmed);
    }
  }
  flushParagraph();

  return paragraphs.join('\n\n');
}

/// Cleans layout artifacts; keeps paragraph breaks unless the next line
/// clearly continues the same sentence (e.g. starts with a lowercase letter).
String autoFixExtractedPdfText(String raw) {
  if (raw.isEmpty) return raw;

  var s = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');

  // NBSP and other space-like characters → normal space
  s = s.replaceAll(RegExp(r'[\u00A0\u2000-\u200B\u202F\u205F\u3000]'), ' ');

  // Hyphenation at line breaks: "exam-\nple" → "example"
  s = s.replaceAllMapped(
    RegExp(r'(\w)-\s*\n\s*(\w)'),
    (m) => '${m[1]}${m[2]}',
  );

  return _mergeLinesPreservingParagraphs(s).trim();
}
