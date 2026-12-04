part of 'move.dart';

/// A type of move that wraps another move and extends its functionality.
/// Currently [child] is limited to StandardMoves only.
class const WrapperMove({
  required final StandardMove child,
}) implements Move {
  @override
  bool get capture => child.capture;

  @override
  SquareContent? get capturedPiece => child.capturedPiece;

  @override
  bool get castling => child.castling;

  @override
  PieceKind? get dropPiece => child.dropPiece;

  @override
  bool get enPassant => child.enPassant;

  @override
  SquareIndex get from => child.from;

  @override
  bool get gate => child.gate;

  @override
  bool get handDrop => child.handDrop;

  @override
  PieceKind? get promoPiece => child.promoPiece;

  @override
  bool get promotion => child.promotion;

  @override
  bool get setEnPassant => child.setEnPassant;

  @override
  SquareIndex get to => child.to;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! WrapperMove || other.runtimeType != runtimeType) {
      return false;
    }
    return child == other.child;
  }

  @override
  int get hashCode => Object.hash(runtimeType, child);
}
