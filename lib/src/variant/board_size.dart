part of 'variant.dart';

/// Specifies the dimensions of a board.
class const BoardSize(
  /// The horizontal size, i.e. number of files on the board.
  final int h,

  /// The vertical size, i.e. number of ranks on the board.
  final int v,
) {
  /// The total number of squares on a board of this size.
  int get numSquares => h * v;

  /// The total number of indices in the internal board representation.
  int get numIndices => numSquares * 2;

  /// Returns the shortest dimension.
  int get minDim => min(h, v);

  /// Returns the longest dimension.
  int get maxDim => max(h, v);

  /// Index of the last rank.
  int get maxRank => v - 1;

  /// Index of the last file.
  int get maxFile => h - 1;

  /// The number of indices required to travel one square north.
  int get north => h * 2;

  /// Builds a BoardSize from a string like '8x8'.
  factory fromString(String str) {
    final parts = str.split('x');
    return BoardSize(int.parse(parts.first), int.parse(parts.last));
  }

  String get simpleString => '${h}x$v';

  /// A standard 8x8 board.
  static const standard = BoardSize(8, 8);

  /// A mini 6x6 board.
  static const mini = BoardSize(6, 6);

  /// A Xiangqi board.
  static const xiangqi = BoardSize(9, 10);

  /// Returns the file that [square] is on.
  int file(SquareIndex square) => square.value % (h * 2);

  /// Returns the rank that [square] is on.
  int rank(SquareIndex square) => v - (square.value ~/ (h * 2)) - 1;

  /// Gets the square index at [file] and [rank].
  SquareIndex square(int file, int rank) =>
      SquareIndex((v - rank - 1) * (h * 2) + file);

  /// Converts a 0x88 [square] index into a dense `0 .. numSquares - 1` index
  /// (row-major from the top rank down, matching [GameOutputs.boardSymbols]).
  int denseIndex(SquareIndex square) =>
      (square.value ~/ (h * 2)) * h + (square.value % (h * 2));

  /// Converts a dense `0 .. numSquares - 1` index into a 0x88 [SquareIndex].
  SquareIndex fromDenseIndex(int index) =>
      SquareIndex((index ~/ h) * (h * 2) + (index % h));

  /// Returns true if [a] and [b] are facing.
  /// Useful for Xiangqi's flying generals rule.
  bool squaresOnSameFile(SquareIndex a, SquareIndex b) => file(a) == file(b);

  /// Returns true if [a] and [b] are on the same rank.
  bool squaresOnSameRank(SquareIndex a, SquareIndex b) => rank(a) == rank(b);

  /// Whether [a] and [b] are connected by a rook move.
  bool orthogonallyConnected(SquareIndex a, SquareIndex b) =>
      squaresOnSameFile(a, b) || squaresOnSameRank(a, b);

  /// Whether [a] and [b] are connected by a bishop move.
  bool diagonallyConnected(SquareIndex a, SquareIndex b) =>
      (rank(b) - rank(a)).abs() == (file(b) - file(a)).abs();

  /// Gets a Direction between [a] and [b].
  Direction directionBetween(SquareIndex a, SquareIndex b) =>
      Direction(file(b) - file(a), rank(b) - rank(a));

  /// [a] and [b] are square names like 'd4', 'h10'.
  Direction directionBetweenString(String a, String b) =>
      directionBetween(squareNumber(a), squareNumber(b));

  /// Determine what sort of direction connects [a] and  [b].
  DirectionType directionTypeBetween(SquareIndex a, SquareIndex b) =>
      directionBetween(a, b).type;

  /// [a] and [b] are square names like 'd4', 'h10'.
  DirectionType directionTypeBetweenString(String a, String b) =>
      directionTypeBetween(squareNumber(a), squareNumber(b));

  /// Whether [a] and [b] are connected by a move in [direction].
  bool connected(SquareIndex a, SquareIndex b, Direction direction) {
    int fileDiff = file(b) - file(a);
    if (direction.h == 0 && fileDiff != 0) return false;
    int rankDiff = rank(b) - rank(a);
    if (direction.v == 0 && rankDiff != 0) return false;
    if (direction.h != 0 && fileDiff % direction.h != 0) return false;
    if (direction.v != 0 && rankDiff % direction.v != 0) return false;
    return true;
  }

  /// Get the first rank for player [colour].
  int firstRank(Colour colour) => colour == .white ? Bishop.rank1 : maxRank;

  /// Get the last rank (i.e. promotion rank) for player [colour].
  int lastRank(Colour colour) => firstRank(colour.opponent);

  // Returns true if [square] is within the bounds of [region].
  bool inRegion(SquareIndex square, Region region) =>
      region.contains(file(square), rank(square));

  /// Determines whether a square is on the board.
  bool onBoard(SquareIndex square) {
    if (square.value < 0) return false;
    if (square.value >= numIndices) return false;
    int x = square.value % (h * 2);
    return x < h;
  }

  /// Returns all the squares in [area], translated to [centre] - a square id.
  Iterable<SquareIndex> squaresForArea(SquareIndex centre, Area area) =>
      area.translate(file(centre), rank(centre)).squares(this);

  /// Returns all of the squares in [region].
  /// If you want to find the squares for an `Area`, use `squaresForArea()`.
  Iterable<SquareIndex> squaresForRegion(Region region) => region.squares(this);

  /// Returns the name for a square, according to chess conventions, e.g. c6, b1.
  String squareName(SquareIndex square) {
    int rank = v - (square.value ~/ (h * 2));
    int file = square.value % (h * 2);
    String fileName = String.fromCharCode(Bishop.asciiA + file);
    return '$fileName$rank';
  }

  static final RegExp _squareNameRegex = RegExp(r'^([A-Za-z])([1-9][0-9]*)$');

  /// Check whether a square name is valid for this board size.
  bool isValidSquareName(String name) {
    final RegExpMatch? match = _squareNameRegex.firstMatch(name);
    if (match == null) return false;
    final int fileNum =
        match.group(1)!.toLowerCase().codeUnitAt(0) - Bishop.asciiA;
    if (fileNum < 0 || fileNum >= h) return false;
    final int? rank = int.tryParse(match.group(2)!);
    if (rank == null || rank < 1 || rank > v) return false;
    return true;
  }

  /// Returns the square id for a square with [name].
  SquareIndex squareNumber(String name) {
    name = name.toLowerCase();
    final RegExpMatch? match = _squareNameRegex.firstMatch(name);
    assert(match != null, 'Invalid square name: $name');
    assert(match!.groupCount == 2, 'Invalid square name: $name');
    final String file = match!.group(1)!;
    final String rank = match.group(2)!;
    final int fileNum = file.codeUnits[0] - Bishop.asciiA;
    final int rankNum = v - int.parse(rank);
    return SquareIndex(rankNum * h * 2 + fileNum);
  }

  /// Gets the secret (off-board) square [i], for storing flags in.
  SquareIndex secretSquare(int i) =>
      SquareIndex(((i ~/ h) * 2 * h) + (i % h) + h);

  @override
  String toString() => 'BoardSize($h, $v)';

  @override
  int get hashCode => Object.hash(h, v);

  @override
  bool operator ==(Object other) =>
      other is BoardSize && other.h == h && other.v == v;
}
