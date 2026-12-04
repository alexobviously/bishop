part of 'move.dart';

/// A move that simply passes the turn for the active player.
class const PassMove() extends Move {
  @override
  SquareIndex get from => Bishop.invalid;
  @override
  SquareIndex get to => Bishop.invalid;

  String algebraic() => 'pass';
}
