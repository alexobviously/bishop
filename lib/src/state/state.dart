import 'package:bishop/bishop.dart';

part 'masked_state.dart';
part 'state_meta.dart';
part 'state_transformer.dart';

/// A record of the game's state at a particular move.
class const BishopState({
  /// The contents of each square on the board.
  required final Board board,

  /// The previous move that was played. If null, the game has just started.
  final Move? move,

  /// Contains the string representations of [move], and the variant.
  /// Since these can be expensive to calculate, this will only be present in
  /// mainline moves, i.e. moves actually made by a player, rather than ones
  /// being generated for move legalisation.
  final StateMeta? meta,

  /// The player who can make the next move.
  required final Colour turn,

  /// How many half moves have been played since the last capture or pawn move.
  required final int halfMoves,

  // todo: refactor so we store number of half moves instead
  /// How many full moves have been played in the entire game.
  required final int fullMoves,

  /// The current castling rights of both players.
  required final CastlingRights castlingRights,

  /// The en passant square, if one is available.
  final SquareIndex? epSquare,

  /// The squares the kings (or equivalent) currently reside on.
  /// Index 0 - white, index 1 - black.
  required final List<SquareIndex> royalSquares,

  /// The squares that the castling pieces currently reside on.
  /// This will usually be equivalent to [royalSquares].
  required final List<SquareIndex> castlingSquares,

  /// A list of files that have been untouched for each player.
  /// For use with e.g. Seirawan chess, where pieces can only be gated on files
  /// that haven't had their pieces move yet.
  /// Only works for variants where all non-pawn pieces start on the back rank.
  required final List<List<int>> virginFiles,

  /// Two lists of pieces, for each player's hand.
  /// Index 0 - white, index 1 - black.
  final List<Hand>? hands,

  /// Two lists of pieces, for each player's gate.
  /// Index 0 - white, index 1 - black.
  final List<Hand>? gates,

  /// A list of pieces each player has.
  required final List<int> pieces,

  /// The number of times each player has been checked.
  /// For use with variants such as three-check.
  final List<int> checks = const [0, 0],

  /// This should be null most of the time. Used to indicate special case
  /// win conditions that have been met by a preceding move.
  final GameResult? result,

  /// The Zobrist hash of the game state.
  /// Needs to be set after construction of the first hash, but otherwise is
  /// updated in `Game.makeMove()`.
  final int hash = 0,
}) {
  int get moveNumber => fullMoves - (turn == Bishop.white ? 1 : 0);
  bool get invalidMove => result is InvalidMoveResult;

  /// The total number of pieces currently in play belonging to [player].
  int pieceCount(Colour player) {
    // super ugly but efficient
    int count = 0;
    for (int i = player.value; i < pieces.length; i += 2) {
      count += pieces[i];
    }
    return count;
  }

  int get whitePieceCount => pieceCount(Bishop.white);
  int get blackPieceCount => pieceCount(Bishop.black);
  Set<PieceKind> handPieceTypes(Colour colour) =>
      hands != null ? hands![colour].toSet() : {};

  @override
  String toString() => 'State(turn: $turn, moves: $fullMoves, hash: $hash)';

  /// Compares two [BishopState] instances by their semantic game-state values.
  ///
  /// [meta] is intentionally excluded because it only caches presentation and
  /// variant metadata (e.g. algebraic/SAN move strings) for mainline moves;
  /// otherwise identical states with and without [meta] are equal.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BishopState &&
          other.runtimeType == runtimeType &&
          turn == other.turn &&
          halfMoves == other.halfMoves &&
          fullMoves == other.fullMoves &&
          castlingRights == other.castlingRights &&
          epSquare == other.epSquare &&
          hash == other.hash &&
          move == other.move &&
          result == other.result &&
          _listEquals(board.squares, other.board.squares) &&
          _listEquals(royalSquares, other.royalSquares) &&
          _listEquals(castlingSquares, other.castlingSquares) &&
          _nestedListEquals(virginFiles, other.virginFiles) &&
          _nullableNestedListEquals(hands, other.hands) &&
          _nullableNestedListEquals(gates, other.gates) &&
          _listEquals(pieces, other.pieces) &&
          _listEquals(checks, other.checks);

  @override
  int get hashCode => Object.hash(
    runtimeType,
    turn,
    halfMoves,
    fullMoves,
    castlingRights,
    epSquare,
    hash,
    move,
    result,
    Object.hashAll(board.squares),
    Object.hashAll(royalSquares),
    Object.hashAll(castlingSquares),
    _nestedListHash(virginFiles),
    _nullableNestedListHash(hands),
    _nullableNestedListHash(gates),
    Object.hashAll(pieces),
    Object.hashAll(checks),
  );

  BishopState copyWith({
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
  }) => BishopState(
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
    result: result ?? this.result,
    hash: hash ?? this.hash,
  );

  BishopState executeActions({
    required ActionTrigger trigger,
    Iterable<Action>? actions,
    Zobrist? zobrist,
  }) {
    if (invalidMove) return this;
    actions ??= trigger.variant.actionsForTrigger(trigger);
    if (actions.isEmpty) return this;
    final action = actions.first;
    BishopState state = this;
    if (action.condition?.call(trigger) ?? true) {
      state = applyEffects(
        effects: action.action(trigger),
        size: trigger.variant.boardSize,
        zobrist: zobrist,
      );
    }
    return actions.length > 1
        ? state.executeActions(
            trigger: trigger.copyWith(state: state),
            actions: actions.skip(1),
            zobrist: zobrist,
          )
        : state;
  }

  BishopState applyEffects({
    required Iterable<ActionEffect> effects,
    required BoardSize size,
    Zobrist? zobrist,
  }) {
    if (invalidMove) return this;
    if (effects.isEmpty) return this;
    int hash = this.hash;
    Board board = this.board.copy();
    List<int> pieces = [...this.pieces];
    GameResult? result = this.result;
    List<Hand>? hands = this.hands != null
        ? List.generate(this.hands!.length, (i) => List.from(this.hands![i]))
        : null;

    for (ActionEffect effect in effects) {
      if (effect is EffectModifySquare) {
        if (zobrist != null && effect.content.isNotEmpty) {
          hash ^=
              zobrist.table[effect.square.value][effect.content.piece.value];
        }
        bool capture = board[effect.square].isNotEmpty;
        if (capture) {
          final piece = board[effect.square].piece;
          if (zobrist != null) {
            hash ^= zobrist.table[effect.square.value][piece.value];
          }
          pieces[piece.value]--;
        }

        board[effect.square] = effect.content;
        if (effect.content.isNotEmpty) {
          pieces[effect.content.piece.value]++;
        }
      } else if (effect is EffectSetCustomState) {
        board[SquareIndex(effect.variable + size.h)] = .customState(
          effect.value,
        );
      } else if (effect is EffectSetGameResult) {
        result = effect.result;
      } else if (effect is EffectAddToHand) {
        if (hands != null) {
          hands[effect.player].add(effect.piece);
          pieces[Piece.from(effect.piece, effect.player).value]++;
        }
      } else if (effect is EffectRemoveFromHand) {
        if (hands != null) {
          if (hands[effect.player].contains(effect.piece)) {
            hands[effect.player].remove(effect.piece);
            pieces[Piece.from(effect.piece, effect.player).value]--;
          }
        }
      }
    }

    return copyWith(
      board: board,
      hash: hash,
      result: result,
      pieces: pieces,
      hands: hands,
    );
  }

  /// Generates an ASCII representation of the board.
  String ascii({bool unicode = false, BuiltVariant? variant}) =>
      boardToAscii(board, variant: variant ?? meta?.variant, unicode: unicode);

  /// Returns a map of all captured pieces.
  /// This assumes that the game started with the same number of pieces as
  /// are present in the start position of the variant.
  /// NOTE: this function will crash for states with no [meta], so only use
  /// this on the mainline.
  Map<String, int> capturedPieces() => meta!.variant.capturedPiecesStr(this);

  /// Returns a list of all captured pieces.
  /// /// This assumes that the game started with the same number of pieces as
  /// are present in the start position of the variant.
  /// NOTE: this function will crash for states with no [meta], so only use
  /// this on the mainline.
  List<String> capturedPiecesList() => expandCountMap(capturedPieces());

  String pieceOnSquare(String square) {
    final sq = meta!.variant.boardSize.squareNumber(square);
    return meta!.variant.pieceSymbol(board[sq].kind, board[sq].colour);
  }

  BishopState transform([Colour? player]) =>
      meta?.variant.transformState(this, player) ?? this;
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _nestedListEquals<T>(List<List<T>> a, List<List<T>> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (!_listEquals(a[i], b[i])) return false;
  }
  return true;
}

bool _nullableNestedListEquals<T>(List<List<T>>? a, List<List<T>>? b) {
  if (identical(a, b)) return true;
  if (a == null || b == null) return false;
  return _nestedListEquals(a, b);
}

int _nestedListHash<T>(List<List<T>> lists) =>
    Object.hashAll(lists.map(Object.hashAll));

int? _nullableNestedListHash<T>(List<List<T>>? lists) =>
    lists == null ? null : _nestedListHash(lists);
