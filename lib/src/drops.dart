import 'package:bishop/bishop.dart';

typedef DropBuilderFunction = List<Move> Function(MoveParams params);

abstract class Drops {
  static DropBuilderFunction standard({bool restrictPromoPieces = true}) =>
      (MoveParams params) {
        final state = params.state;
        Set<PieceKind> hand = state.handPieceTypes(params.colour);
        if (hand.isEmpty) return [];
        final variant = params.variant;
        final size = variant.boardSize;
        List<Move> drops = [];
        for (int i = 0; i < size.numIndices; i++) {
          final sq = SquareIndex(i);
          if (!size.onBoard(sq)) continue;
          if (state.board[sq].isNotEmpty) continue;
          int hRank = size.rank(sq);
          bool onEdgeRank = hRank == Bishop.rank1 || hRank == size.maxRank;
          for (final p in hand) {
            if (restrictPromoPieces) {
              if (onEdgeRank &&
                  variant.pieces[p.value].type.promoOptions.canPromote) {
                continue;
              }
            }
            final m = DropMove(to: sq, piece: p);
            // NormalMove m = NormalMove.drop(to: sq, dropPiece: p);
            drops.add(m);
          }
        }
        return drops;
      };

  static DropBuilderFunction pair(
    DropBuilderFunction white,
    DropBuilderFunction black,
  ) =>
      (params) => params.colour == Bishop.white ? white(params) : black(params);

  static DropBuilderFunction none() =>
      (_) => [];

  static DropBuilderFunction region(Region region) => (MoveParams params) {
    Set<PieceKind> hand = params.state.handPieceTypes(params.colour);
    if (hand.isEmpty) return [];
    final size = params.variant.boardSize;
    List<Move> drops = [];
    for (final sq in size.squaresForRegion(region)) {
      if (!size.onBoard(sq)) continue;
      if (params.state.board[sq].isNotEmpty) continue;
      drops.addAll(hand.map((e) => DropMove(to: sq, piece: e)));
    }
    return drops;
  };

  static DropBuilderFunction regions(Region? white, Region? black) => pair(
    white == null ? none() : region(white),
    black == null ? none() : region(black),
  );
}
