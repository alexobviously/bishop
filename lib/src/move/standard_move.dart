part of 'move.dart';

/// A representation of a single move.
/// This is a move that is made in a game, not a definition of a type of move
/// that can be made by a piece. For that, see `MoveDefinition`.
class const StandardMove({
  /// The board location this move starts at.
  @override required final SquareIndex from,

  /// The board location this move ends at.
  @override required final SquareIndex to,

  /// The piece (including colour and flags) that is being captured, if one is.
  @override final SquareContent? capturedPiece,

  /// The piece that exists before the promotion.
  final PieceKind? promoSource,

  /// The piece (type only) that is being promoted to.
  @override final PieceKind? promoPiece,

  /// If this is a castling move, in which direction is castling happening?
  final CastlingDirection? castlingDir,

  /// The square where the castling piece (e.g. a rook), is located.
  final SquareIndex? castlingPieceSquare,

  /// If this move is en passant.
  @override final bool enPassant = false,

  /// If this move sets the en passant flag.
  @override final bool setEnPassant = false,
}) extends Move {
  /// Whether a piece is captured as a result of this move.
  @override
  bool get capture => capturedPiece != null;

  /// Whether the moved piece is promoted.
  @override
  bool get promotion => promoPiece != null;

  /// Whether this is a castling move.
  @override
  bool get castling => castlingDir != null;

  @override
  String toString() {
    List<String> params = ['from: $from', 'to: $to'];
    if (promotion) params.add('promo: $promoPiece');
    if (castling) params.add('castling: $castlingDir');
    if (enPassant) params.add('enPassant');
    if (setEnPassant) params.add('setEnPassant');
    return 'Move(${params.join(', ')})';
  }

  StandardMove copyWith({
    SquareIndex? from,
    SquareIndex? to,
    SquareContent? capturedPiece,
    PieceKind? promoSource,
    PieceKind? promoPiece,
    CastlingDirection? castlingDir,
    SquareIndex? castlingPieceSquare,
    bool? enPassant,
    bool? setEnPassant,
  }) {
    return StandardMove(
      from: from ?? this.from,
      to: to ?? this.to,
      capturedPiece: capturedPiece ?? this.capturedPiece,
      promoSource: promoSource ?? this.promoSource,
      promoPiece: promoPiece ?? this.promoPiece,
      castlingDir: castlingDir ?? this.castlingDir,
      castlingPieceSquare: castlingPieceSquare ?? this.castlingPieceSquare,
      enPassant: enPassant ?? this.enPassant,
      setEnPassant: setEnPassant ?? this.setEnPassant,
    );
  }

  /// Provides the most basic algebraic form of the move.
  /// This is not entirely descriptive, and doesn't provide information on promo
  /// or gated pieces, for example.
  /// Use `Game.toAlgebraic` in almost every situation.
  String algebraic({
    BoardSize size = BoardSize.standard,
    bool useRookForCastling = false,
  }) {
    String fromStr = from == Bishop.hand ? '@' : size.squareName(from);
    String toStr = size.squareName(
      (castling && useRookForCastling) ? castlingPieceSquare! : to,
    );
    return '$fromStr$toStr';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! StandardMove || other.runtimeType != runtimeType) {
      return false;
    }
    return from == other.from &&
        to == other.to &&
        capturedPiece == other.capturedPiece &&
        promoSource == other.promoSource &&
        promoPiece == other.promoPiece &&
        castlingDir == other.castlingDir &&
        castlingPieceSquare == other.castlingPieceSquare &&
        enPassant == other.enPassant &&
        setEnPassant == other.setEnPassant;
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    from,
    to,
    capturedPiece,
    promoSource,
    promoPiece,
    castlingDir,
    castlingPieceSquare,
    enPassant,
    setEnPassant,
  );
}
