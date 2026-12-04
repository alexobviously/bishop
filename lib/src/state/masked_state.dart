part of 'state.dart';

class const MaskedState({
  required final List<int> mask,
  final bool maskedHands = false,
  final bool maskedGates = false,
  required super.board,
  super.move,
  super.meta,
  required super.turn,
  required super.halfMoves,
  required super.fullMoves,
  required super.castlingRights,
  super.epSquare,
  required super.royalSquares,
  required super.castlingSquares,
  required super.virginFiles,
  super.hands,
  super.gates,
  required super.pieces,
  super.checks = const [0, 0],
  super.result,
  super.hash = 0,
}) extends BishopState {
  Iterable<SquareIndex> get visibleSquares => mask
      .asMap()
      .entries
      .where((e) => e.value > 0)
      .map((e) => SquareIndex(e.key));
  Iterable<SquareIndex> get invisibleSquares => mask
      .asMap()
      .entries
      .where((e) => e.value < 1)
      .map((e) => SquareIndex(e.key));

  factory mask({
    required List<int> mask,
    required BishopState state,
  }) {
    final board = maskBoard(state.board, mask);
    // todo: count pieces
    return MaskedState(
      mask: mask,
      board: board,
      move: state.move,
      meta: state.meta,
      turn: state.turn,
      halfMoves: state.halfMoves,
      fullMoves: state.fullMoves,
      castlingRights: state.castlingRights,
      epSquare: state.epSquare,
      royalSquares: state.royalSquares,
      castlingSquares: state.castlingSquares,
      virginFiles: state.virginFiles,
      hands: state.hands,
      gates: state.gates,
      pieces: state.pieces,
      checks: state.checks,
      result: state.result,
      hash: state.hash,
    );
  }

  factory fromBishopState(
    BishopState state,
    List<int> mask, {
    Board? board,
    List<Hand>? hands,
    List<Hand>? gates,
    List<int>? pieces,
  }) {
    return MaskedState(
      mask: mask,
      board: board ?? state.board,
      move: state.move,
      meta: state.meta,
      turn: state.turn,
      halfMoves: state.halfMoves,
      fullMoves: state.fullMoves,
      castlingRights: state.castlingRights,
      epSquare: state.epSquare,
      royalSquares: state.royalSquares,
      castlingSquares: state.castlingSquares,
      virginFiles: state.virginFiles,
      hands: hands ?? state.hands,
      gates: gates ?? state.gates,
      pieces: pieces ?? state.pieces,
      checks: state.checks,
      result: state.result,
      hash: state.hash,
    );
  }

  @override
  MaskedState copyWith({
    List<int>? mask,
    Board? board,
    Move? move,
    StateMeta? meta,
    Colour? turn,
    int? halfMoves,
    int? fullMoves,
    CastlingRights? castlingRights,
    SquareIndex? epSquare,
    List<SquareIndex>? royalSquares,
    List<SquareIndex>? castlingSquares,
    List<List<int>>? virginFiles,
    List<Hand>? hands,
    List<Hand>? gates,
    List<int>? pieces,
    List<int>? checks,
    GameResult? result,
    int? hash,
  }) {
    return MaskedState(
      mask: mask ?? this.mask,
      board: board ?? this.board,
      move: move ?? this.move,
      meta: meta ?? this.meta,
      turn: turn ?? this.turn,
      halfMoves: halfMoves ?? this.halfMoves,
      fullMoves: fullMoves ?? this.fullMoves,
      castlingRights: castlingRights ?? this.castlingRights,
      epSquare: epSquare ?? this.epSquare,
      royalSquares: royalSquares ?? this.royalSquares,
      castlingSquares: castlingSquares ?? this.castlingSquares,
      virginFiles: virginFiles ?? this.virginFiles,
      hands: hands ?? this.hands,
      gates: gates ?? this.gates,
      pieces: pieces ?? this.pieces,
      checks: checks ?? this.checks,
      hash: hash ?? this.hash,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MaskedState &&
          super == other &&
          maskedHands == other.maskedHands &&
          maskedGates == other.maskedGates &&
          _listEquals(mask, other.mask);

  @override
  int get hashCode => Object.hash(
    super.hashCode,
    maskedHands,
    maskedGates,
    Object.hashAll(mask),
  );
}
