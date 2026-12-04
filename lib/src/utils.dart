import 'package:bishop/bishop.dart';

bool isNumeric(String s) {
  return RegExp(r'^-?[0-9]+$').hasMatch(s);
}

bool isAlpha(String str) {
  return RegExp(r'^[a-zA-Z]+$').hasMatch(str);
}

String replaceMultiple(
  String source,
  List<String> originals,
  List<String> replacements,
) {
  assert(originals.length == replacements.length);
  String output = source;
  for (int i = 0; i < originals.length; i++) {
    output = output.replaceAll(originals[i], replacements[i]);
  }
  return output;
}

bool validateFen({
  required Variant variant,
  required String fen,
  bool strict = false,
}) {
  try {
    Game g = Game(variant: variant);
    g.loadFen(fen, strict: strict);
  } catch (e) {
    print('$e ($fen)');
    return false;
  }
  return true;
}

/// Looks up a built in variant by name.
/// If [allowIncomplete], partial matches are allowed.
Variant? variantFromString(String name, {bool allowIncomplete = true}) =>
    Variants.match(name, allowIncomplete: allowIncomplete)?.build();

/// Generates an ASCII representation of the board.
String boardToAscii(
  Board board, {
  bool unicode = false,
  BuiltVariant? variant,
}) {
  variant ??= BuiltVariant.standard();
  String border = '   +${'-' * (variant.boardSize.h * 3)}+';
  String output = '$border\n';
  for (int i in Iterable<int>.generate(variant.boardSize.v).toList()) {
    int rank = variant.boardSize.v - i;
    String rankStr = rank > 9 ? '$rank |' : ' $rank |';
    output = '$output$rankStr';
    for (int j in Iterable<int>.generate(variant.boardSize.h).toList()) {
      SquareContent sq = board[SquareIndex(i * variant.boardSize.h * 2 + j)];
      String char = variant.pieces[sq.kind.value].char(sq.colour);
      if (unicode && Bishop.unicodePieces.containsKey(char)) {
        char = Bishop.unicodePieces[char]!;
      }
      output = '$output $char ';
    }
    output = '$output|\n';
  }
  output = '$output$border\n     ';
  for (String i in Iterable<int>.generate(
    variant.boardSize.h,
  ).map((e) => String.fromCharCode(e + 97)).toList()) {
    output = '$output$i  ';
  }
  return output;
}

Map<String, int> countPiecesInFen(String pos) {
  pos = pos.split(' ').first;
  final r = RegExp(r'([A-Za-z])');
  Map<String, int> pieces = {};
  void increment(String piece) => pieces[piece] = (pieces[piece] ?? 0) + 1;
  for (String c in r.allMatches(pos).map((e) => e.group(0)!)) {
    increment(c);
  }
  return pieces;
}

/// Converts a map where the values are counts to a list.
/// For example, `{'P': 3, 'B': 1} => ['P', 'P', 'P', 'B']`.
List<T> expandCountMap<T>(Map<T, int> input) =>
    input.entries.expand((e) => List.filled(e.value, e.key)).toList();

/// Builds a simple board mask from a list of visible squares.
/// A value of 1 in the mask indicates a visible square, and 0 is invisible.
List<int> buildMask(BoardSize size, Iterable<SquareIndex> visibleSquares) =>
    List.generate(
      size.numIndices,
      (i) => visibleSquares.contains(SquareIndex(i)) ? 1 : 0,
    );

/// Masks [board] with a simple [mask], such as the one built by `buildMask`.
Board maskBoard(Board board, List<int> mask) => Board(
  board.squares
      .asMap()
      .entries
      .map((e) => mask[e.key] == 0 ? SquareContent.empty : e.value)
      .toList(),
);

/// Gets all squares that are visible for [player] in [state], given all of
/// their pieces can see [area] around them.
Set<SquareIndex> visibleSquares({
  required Board board,
  required BoardSize size,
  required Colour player,
  required Area area,
}) => board.squares
    .asMap()
    .entries
    .where((e) => e.value.isNotEmpty && e.value.colour == player)
    .map((e) => SquareIndex(e.key))
    .expand((e) => size.squaresForArea(e, area))
    .toSet();
