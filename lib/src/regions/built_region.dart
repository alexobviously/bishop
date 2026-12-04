part of 'regions.dart';

/// A region that is created from a `BoardRegion` when `BuiltVariant` is built.
class const BuiltRegion(
  final List<SquareIndex> boardSquares,
  final BoardSize size,
) implements Region {
  bool containsSquare(SquareIndex square) => boardSquares.contains(square);

  @override
  bool contains(int file, int rank) => containsSquare(size.square(file, rank));

  @override
  List<SquareIndex> squares(BoardSize size) => boardSquares;

  @override
  Region translate(int x, int y) => BuiltRegion(
    boardSquares
        .map((e) => size.square(size.file(e) + x, size.rank(e) + y))
        .toList(),
    size,
  );
}
