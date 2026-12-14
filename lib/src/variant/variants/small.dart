part of '../variant.dart';

/// Variants of chess played on smaller boards.
class SmallVariants {
  static Variant mini() {
    Variant standard = Variant.standard();
    return standard
        .copyWith(
          name: 'Mini Chess',
          boardSize: .mini,
          startPosition: 'rbnkbr/pppppp/6/6/PPPPPP/RBNKBR w KQkq - 0 1',
          castlingOptions: .mini,
          enPassant: false,
        )
        .withPiece('P', PieceType.simplePawn());
  }

  static Variant miniRandom() {
    Variant mini = Variant.mini();
    return mini.copyWith(
      name: 'Mini Random',
      startPosBuilder: const RandomChessStartPosBuilder(size: .mini),
      castlingOptions: .miniRandom,
      outputOptions: .chess960,
    );
  }

  static Variant micro() {
    Variant standard = Variant.standard();
    return standard.copyWith(
      name: 'Micro Chess',
      boardSize: const BoardSize(5, 5),
      startPosition: 'rnbqk/ppppp/5/PPPPP/RNBQK w Qq - 0 1',
      castlingOptions: .micro,
    );
  }

  static Variant nano() {
    Variant standard = Variant.standard();
    return standard.copyWith(
      name: 'Nano Chess',
      boardSize: const BoardSize(4, 5),
      startPosition: 'knbr/p3/4/3P/RBNK w Qk - 0 1',
      castlingOptions: .nano,
    );
  }

  /// Dragonfly Chess (7x7, no queens): captured non-pawn pieces enter the
  /// capturing player's hand, and pawns must promote to a piece currently in
  /// the opponent's hand (consuming it).
  static Variant dragonfly() => Variant(
    name: 'Dragonfly',
    boardSize: const BoardSize(7, 7),
    startPosition: 'rbbknnr/ppppppp/7/7/7/PPPPPPP/RBBKNNR[] w KQkq - 0 1',
    castlingOptions: const CastlingOptions(
      enabled: true,
      kTarget: Bishop.fileF,
      qTarget: Bishop.fileB,
      fixedRooks: true,
      kRook: Bishop.fileG,
      qRook: Bishop.fileA,
      rookPiece: 'R',
    ),
    handOptions: const HandOptions(
      enableHands: true,
      addCapturesToHand: true,
      excludedPieces: ['P'],
    ),
    promotionOptions: PromotionOptions.fromHand(useOpponentHand: true),
    enPassant: false,
    halfMoveDraw: 100,
    repetitionDraw: 3,
    pieceTypes: {
      'K': .king(),
      'R': .rook(),
      'B': .bishop(),
      'N': .knight(),
      'P': .simplePawn(),
    },
  );
}
