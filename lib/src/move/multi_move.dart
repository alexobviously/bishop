part of 'move.dart';

/// A move that consists of multiple steps.
/// Not yet fully implemented.
class const MultiMove({
  required final List<Move> moves,
}) extends Move {
  @override
  SquareIndex get from => moves.first.from;

  @override
  SquareIndex get to => moves.last.to;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! MultiMove || other.runtimeType != runtimeType) {
      return false;
    }
    if (moves.length != other.moves.length) return false;
    for (int i = 0; i < moves.length; i++) {
      if (moves[i] != other.moves[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(runtimeType, Object.hashAll(moves));
}
