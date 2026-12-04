import 'package:bishop/bishop.dart';

part 'drop_move.dart';
part 'gating_move.dart';
part 'move_meta.dart';
part 'multi_move.dart';
part 'standard_move.dart';
part 'static_move.dart';
part 'pass_move.dart';
part 'wrapper_move.dart';

abstract class const Move() {
  /// The board location this move starts at.
  SquareIndex get from;

  /// The board location this move ends at.
  SquareIndex get to;

  /// The piece (including colour and flags) that is being captured, if one is.
  SquareContent? get capturedPiece => null;

  /// Whether a piece is captured as a result of this move.
  bool get capture => false;

  /// If this move is en passant.
  bool get enPassant => false;

  /// If this move sets the en passant flag.
  bool get setEnPassant => false;

  /// The piece (type only) that is being promoted to.
  PieceKind? get promoPiece => null;

  /// Whether the moved piece is promoted.
  bool get promotion => false;

  /// Whether this is a castling move.
  bool get castling => false;

  /// Whether this is a gated drop, e.g. the drops in Seirawan chess.
  bool get gate => false;

  /// Whether this is a drop move where the piece came from the hand to an empty
  /// square, e.g. the drops in Crazyhouse.
  bool get handDrop => false;

  /// The piece (type only) that is being dropped, if one is.
  PieceKind? get dropPiece => null;

  @override
  int get hashCode => Object.hash(
    runtimeType,
    from,
    to,
    capturedPiece,
    capture,
    promoPiece,
    promotion,
    enPassant,
    setEnPassant,
    castling,
    gate,
    handDrop,
    dropPiece,
  );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! Move || other.runtimeType != runtimeType) return false;

    return from == other.from &&
        to == other.to &&
        capturedPiece == other.capturedPiece &&
        capture == other.capture &&
        promoPiece == other.promoPiece &&
        promotion == other.promotion &&
        enPassant == other.enPassant &&
        setEnPassant == other.setEnPassant &&
        castling == other.castling &&
        gate == other.gate &&
        handDrop == other.handDrop &&
        dropPiece == other.dropPiece;
  }
}
