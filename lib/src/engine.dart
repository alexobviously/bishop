import 'dart:math';
import 'dart:typed_data';

import 'package:bishop/bishop.dart';

/// The bound type for an entry in the [TranspositionTable].
enum TTBound {
  /// The minimax evaluation is exact (alpha < eval < beta).
  exact,

  /// A beta-cutoff occurred; the true score is at least this value (eval >= beta).
  lowerBound,

  /// A fail-low occurred; the true score is at most this value (eval <= alpha).
  upperBound,
}

/// An entry in the [TranspositionTable].
class const TTEntry({
  required final int hash,
  required final int depth,
  required final int value,
  required final TTBound bound,
  final Move? bestMove,
  final int age = 0,
});

/// A fixed-size transposition table using Zobrist hashing to cache evaluations,
/// avoid re-searching identical subtrees, and order best moves first.
class TranspositionTable {
  static const int defaultSize =
      1 << 20; // 1,048,576 entries (~64 MB when saturated)

  final int size;
  final int mask;
  final List<TTEntry?> _table;
  int age = 0;

  TranspositionTable({int size = defaultSize})
    : size = _nextPowerOf2(size),
      mask = _nextPowerOf2(size) - 1,
      _table = List<TTEntry?>.filled(_nextPowerOf2(size), null);

  static int _nextPowerOf2(int n) {
    if (n <= 1) return 1;
    int p = 1;
    while (p < n) {
      p <<= 1;
    }
    return p;
  }

  /// Increments search age for the new search iteration, allowing older entries
  /// to be safely replaced.
  void newSearch() {
    age++;
  }

  /// Clears all entries in the table and resets the age counter.
  void clear() {
    _table.fillRange(0, _table.length, null);
    age = 0;
  }

  /// Looks up a cached entry matching [hash].
  TTEntry? get(int hash) {
    final entry = _table[hash & mask];
    if (entry != null && entry.hash == hash) {
      return entry;
    }
    return null;
  }

  /// Inserts or updates an entry in the table using a depth-preferred with aging scheme.
  void set({
    required int hash,
    required int depth,
    required int value,
    required TTBound bound,
    Move? bestMove,
  }) {
    final idx = hash & mask;
    final existing = _table[idx];
    if (existing == null || existing.age != age || depth >= existing.depth) {
      _table[idx] = TTEntry(
        hash: hash,
        depth: depth,
        value: value,
        bound: bound,
        bestMove: bestMove ?? existing?.bestMove,
        age: age,
      );
    } else if (bestMove != null && existing.bestMove == null) {
      _table[idx] = TTEntry(
        hash: existing.hash,
        depth: existing.depth,
        value: existing.value,
        bound: existing.bound,
        bestMove: bestMove,
        age: existing.age,
      );
    }
  }
}

class Engine({
  required var Game game,
  TranspositionTable? tt,
  final int Function(Game game, Colour player)? evaluator,
}) {
  final TranspositionTable tt = tt ?? TranspositionTable();

  BuiltVariant? _positionalVariant;
  List<Int32List>? _whitePst;
  List<Int32List>? _blackPst;

  /// Returns the static evaluation of the current [game] position in
  /// centipawns from [player]'s perspective (positive favours [player]).
  ///
  /// Defaults to calling [evaluator] if provided, or combining
  /// [evaluateMaterial] and [evaluatePositional] otherwise. Subclasses may
  /// override this method (or its component methods) to provide custom
  /// evaluation logic.
  int evaluate(Colour player) =>
      evaluator?.call(game, player) ??
      (evaluateMaterial(player) + evaluatePositional(player));

  /// Returns the pure material evaluation of the current [game] position
  /// (including hands and gates) from [player]'s perspective, delegating to
  /// [GameUtils.evaluate].
  int evaluateMaterial(Colour player) => game.evaluate(player);

  /// Returns a lightweight, variant-agnostic positional evaluation of the
  /// current [game] position from [player]'s perspective.
  ///
  /// Rewards board centralization for non-royal pieces and forward advancement
  /// for promotable pieces, scaled by each piece's value sign (so zero-value
  /// pieces are ignored and negative-value variants like Antichess invert the
  /// heuristic). Tables are precomputed per [BuiltVariant] for fast lookup.
  int evaluatePositional(Colour player) {
    _ensurePositionalTables();
    final whiteTables = _whitePst!;
    final blackTables = _blackPst!;
    final board = game.board;
    final size = game.size;
    final h = size.h;
    final v = size.v;
    final north = size.north;
    final numPieces = whiteTables.length;

    int score = 0;
    int dense = 0;
    for (int row = 0; row < v; row++) {
      final rowOffset = row * north;
      for (int file = 0; file < h; file++) {
        final sq = board[SquareIndex(rowOffset + file)];
        if (sq.isNotEmpty) {
          final kind = sq.kind.value;
          if (kind < numPieces) {
            final colour = sq.colour;
            if (colour == .white) {
              score += whiteTables[kind][dense];
            } else if (colour == .black) {
              score -= blackTables[kind][dense];
            }
          }
        }
        dense++;
      }
    }

    return player == .white ? score : -score;
  }

  void _ensurePositionalTables() {
    final variant = game.variant;
    if (identical(_positionalVariant, variant)) return;
    _positionalVariant = variant;

    final size = variant.boardSize;
    final h = size.h;
    final v = size.v;
    final numSquares = size.numSquares;
    final pieceDefs = variant.pieces;

    final cf = (h - 1) / 2.0;
    final cr = (v - 1) / 2.0;
    final maxF = cf > 0 ? cf : 1.0;
    final maxR = cr > 0 ? cr : 1.0;
    final rankSpan = v > 1 ? (v - 1).toDouble() : 1.0;

    final whiteTables = List<Int32List>.generate(
      pieceDefs.length,
      (_) => Int32List(numSquares),
    );
    final blackTables = List<Int32List>.generate(
      pieceDefs.length,
      (_) => Int32List(numSquares),
    );

    for (int kind = 1; kind < pieceDefs.length; kind++) {
      final pieceDef = pieceDefs[kind];
      final type = pieceDef.type;
      final sign = pieceDef.value.sign;
      if (sign == 0 || type.royal) continue;

      final isPromotable = type.promoOptions.canPromote;
      final whiteTable = whiteTables[kind];
      final blackTable = blackTables[kind];

      for (int row = 0; row < v; row++) {
        final whiteRank = v - 1 - row;
        final blackRank = row;
        final rc = 1.0 - (whiteRank - cr).abs() / maxR;
        final whiteProgress = whiteRank / rankSpan;
        final blackProgress = blackRank / rankSpan;

        for (int file = 0; file < h; file++) {
          final fc = 1.0 - (file - cf).abs() / maxF;
          final centrality = 0.75 * (fc * rc) + 0.125 * (fc + rc);
          final dense = row * h + file;

          final int whiteBonus;
          final int blackBonus;
          if (isPromotable) {
            final centralScore = centrality * 18.0;
            whiteBonus = (whiteProgress * 18.0 + centralScore).round();
            blackBonus = (blackProgress * 18.0 + centralScore).round();
          } else {
            final score = (centrality * 24.0).round();
            whiteBonus = score;
            blackBonus = score;
          }

          whiteTable[dense] = whiteBonus * sign;
          blackTable[dense] = blackBonus * sign;
        }
      }
    }

    _whitePst = whiteTables;
    _blackPst = blackTables;
  }

  /// Maximum search ply supported for heuristics like killer moves.
  static const int maxPly = 64;

  /// Killer moves table: stores up to two quiet moves per ply that caused a beta cutoff.
  final List<List<Move?>> _killers = List.generate(maxPly, (_) => [null, null]);

  /// Returns the killer moves stored for [ply].
  List<Move?> killersFor(int ply) => ply >= 0 && ply < maxPly
      ? List.unmodifiable(_killers[ply])
      : const [null, null];

  /// Clears all entries in the killer moves table.
  void clearKillers() {
    for (int i = 0; i < maxPly; i++) {
      _killers[i][0] = null;
      _killers[i][1] = null;
    }
  }

  /// Records [move] as a killer move at [ply].
  void storeKiller(int ply, Move move) {
    if (ply < 0 || ply >= maxPly) return;
    if (_killers[ply][0] != move) {
      _killers[ply][1] = _killers[ply][0];
      _killers[ply][0] = move;
    }
  }

  Future<EngineResult> search({
    int maxDepth = 50,
    int timeLimit = 5000,
    int timeBuffer = 2000,
    int debug = 0,
    int printBest = 0,
    bool clearTable = false,
  }) async {
    if (game.gameOver) {
      print(game.drawn ? 'Draw' : 'Checkmate');
      return const EngineResult();
    }
    if (clearTable) tt.clear();
    clearKillers();
    tt.newSearch();

    int endTime = DateTime.now().millisecondsSinceEpoch + timeLimit;
    int endBuffer = endTime + timeBuffer;
    int depthSearched = 0;

    final rootHash = game.state.hash;
    final rootEntry = tt.get(rootHash);
    List<Move> moves = orderMoves(
      game.generateLegalMoves(),
      rootEntry?.bestMove,
    );

    Map<Move, int> evals = {};
    for (Move m in moves) {
      evals[m] = 0;
    }

    for (int depth = 1; depth < maxDepth; depth++) {
      if (debug > 0) print('----- DEPTH $depth -----');
      for (Move m in moves) {
        if (!game.makeMove(m, false)) continue;
        int eval = -negamax(
          depth,
          -Bishop.mateUpper,
          Bishop.mateUpper,
          game.turn.opponent,
          1,
          debug,
        );
        game.undo();
        evals[m] = eval;
        int now = DateTime.now().millisecondsSinceEpoch;
        if (now >= endBuffer) break;
      }
      moves.sort((a, b) => evals[b]!.compareTo(evals[a]!));
      depthSearched = depth;

      // Store root position in TT
      tt.set(
        hash: rootHash,
        depth: depth,
        value: evals[moves.first]!,
        bound: .exact,
        bestMove: moves.first,
      );

      int now = DateTime.now().millisecondsSinceEpoch;
      if (now >= endTime) break;
    }

    if (printBest > 0) {
      print('-- Best Moves --');
      for (Move m in moves.take(printBest)) {
        print('${game.toSan(m)}: ${evals[m]}');
      }
    }

    return EngineResult(
      move: moves.first,
      eval: evals[moves.first],
      depth: depthSearched,
    );
  }

  /// Evaluates cheap terminal conditions (game result, check limit,
  /// elimination, insufficient material, repetition, 50-move rule).
  ///
  /// Returns a score from the perspective of the side to move (`game.turn`),
  /// where [previousPlayer] is the player who just moved (`game.turn.opponent`),
  /// or `null` if the position is non-terminal.
  int? _cheapTerminalEval(Colour previousPlayer, int ply) {
    final stateResult = game.state.result;
    if (stateResult != null) {
      if (stateResult is DrawnGame) return 0;
      if (stateResult is WonGame) {
        return stateResult.winner == previousPlayer
            ? -Bishop.mateUpper + ply
            : Bishop.mateUpper - ply;
      }
    }
    if (game.checkLimitMet) {
      return game.turn.opponent == previousPlayer
          ? -Bishop.mateUpper + ply
          : Bishop.mateUpper - ply;
    }
    final elimCond = game.variant.gameEndConditions[game.turn].elimination;
    if (elimCond.isNotNone && game.eliminated) {
      if (elimCond.isDraw) return 0;
      final winner = elimCond.isWin ? game.turn : game.turn.opponent;
      return winner == previousPlayer
          ? -Bishop.mateUpper + ply
          : Bishop.mateUpper - ply;
    }
    if (game.insufficientMaterial) return 0;
    if (game.repetition) return 0;
    if (game.halfMoveRule) return 0;
    return null;
  }

  int _scoreToTT(int score, int ply) {
    if (score >= Bishop.mateLower) return score + ply;
    if (score <= -Bishop.mateLower) return score - ply;
    return score;
  }

  int _scoreFromTT(int score, int ply) {
    if (score >= Bishop.mateLower) return score - ply;
    if (score <= -Bishop.mateLower) return score + ply;
    return score;
  }

  /// Searches the game tree to [depth] using negamax with alpha-beta pruning
  /// and transposition table cutoffs.
  ///
  /// Scores are returned from the perspective of the side to move (`game.turn`),
  /// where positive values favour `game.turn` and negative values favour
  /// [previousPlayer] (the player who just moved, i.e. `game.turn.opponent`).
  int negamax(
    int depth,
    int alpha,
    int beta,
    Colour previousPlayer, [
    int ply = 0,
    int debug = 0,
  ]) {
    final terminalEval = _cheapTerminalEval(previousPlayer, ply);
    if (terminalEval != null) return terminalEval;

    final hash = game.state.hash;
    final ttEntry = tt.get(hash);

    // 1. TT Cutoff
    if (ttEntry != null && ttEntry.depth >= depth) {
      final ttValue = _scoreFromTT(ttEntry.value, ply);
      final isCutoff = switch (ttEntry.bound) {
        .exact => true,
        .lowerBound => ttValue >= beta,
        .upperBound => ttValue <= alpha,
      };
      if (isCutoff) return ttValue;
    }

    if (depth == 0) return quiescence(alpha, beta, previousPlayer, 6, ply);

    List<Move> moves = game.generateLegalMoves();
    if (moves.isEmpty) {
      if (game.inCheck) {
        return game.turn.opponent == previousPlayer
            ? -Bishop.mateUpper + ply
            : Bishop.mateUpper - ply;
      }
      final stalemateCond = game.variant.gameEndConditions[game.turn].stalemate;
      if (stalemateCond.isDraw) return 0;
      if (stalemateCond.isWin) {
        return game.turn == previousPlayer
            ? -Bishop.mateUpper + ply
            : Bishop.mateUpper - ply;
      }
      return game.turn == previousPlayer
          ? Bishop.mateUpper - ply
          : -Bishop.mateUpper + ply;
    }

    // 2. Move Ordering using TT bestMove and Killer Moves
    final hashMove = ttEntry?.bestMove;
    moves = orderMoves(moves, hashMove, ply);

    int value = -Bishop.mateUpper;
    int a = alpha;
    Move? bestMove;

    for (Move m in moves) {
      if (!game.makeMove(m, false)) continue;
      int v = -negamax(
        depth - 1,
        -beta,
        -a,
        previousPlayer.opponent,
        ply + 1,
        debug - 1,
      );
      game.undo();

      if (v > value) {
        value = v;
        bestMove = m;
      }
      a = max(a, value);
      if (a >= beta) {
        // Beta cutoff occurred: record quiet killer move
        if (!m.capture && ply < maxPly) {
          storeKiller(ply, m);
        }
        break;
      }
    }

    // 3. Store in TT
    final TTBound bound = switch (value) {
      _ when value >= beta => .lowerBound,
      _ when value <= alpha => .upperBound,
      _ => .exact,
    };

    tt.set(
      hash: hash,
      depth: depth,
      value: _scoreToTT(value, ply),
      bound: bound,
      bestMove: bestMove,
    );

    return value;
  }

  /// Quiescence search evaluates only tactical moves (captures, check evasions)
  /// beyond the horizon depth to avoid the "horizon effect".
  ///
  /// Like [negamax], scores are returned from the perspective of the side to
  /// move (`game.turn`), where [previousPlayer] is the player who just moved
  /// (`game.turn.opponent`).
  int quiescence(
    int alpha,
    int beta,
    Colour previousPlayer, [
    int maxQDepth = 6,
    int ply = 0,
  ]) {
    final terminalEval = _cheapTerminalEval(previousPlayer, ply);
    if (terminalEval != null) return terminalEval;

    final inCheck = game.inCheck;
    int a = alpha;

    // Standing pat is allowed only when not in check:
    if (!inCheck) {
      final standPat = evaluate(game.turn);
      if (standPat >= beta) return beta;
      if (standPat > a) a = standPat;
    }

    if (maxQDepth <= 0) return a;

    // Search all evasions if in check; otherwise only captures:
    List<Move> moves = inCheck
        ? game.generateLegalMoves()
        : game.generatePlayerMoves(game.turn, MoveGenParams.onlyCaptures);

    if (moves.isEmpty) {
      if (inCheck) {
        return game.turn.opponent == previousPlayer
            ? -Bishop.mateUpper + ply
            : Bishop.mateUpper - ply;
      }
      return a;
    }

    moves = orderMoves(moves);

    for (Move m in moves) {
      if (!game.makeMove(m, false)) continue;
      int score = -quiescence(
        -beta,
        -a,
        previousPlayer.opponent,
        maxQDepth - 1,
        ply + 1,
      );
      game.undo();

      if (score >= beta) return beta;
      if (score > a) a = score;
    }

    return a;
  }

  /// Assigns a heuristic score to [move] for move ordering.
  /// The transposition table move [hashMove] is prioritized above all others,
  /// followed by MVV-LVA captures, killer moves, promotions, castling, and
  /// positional table deltas for quiet moves.
  int scoreMove(Move move, [Move? hashMove, int ply = 0]) {
    if (hashMove != null && move == hashMove) {
      return 100000;
    }

    int score = 0;
    if (move.capture) {
      final victimValue = switch (move) {
        Move(:final capturedPiece?)
            when capturedPiece.kind.value < game.variant.pieces.length =>
          game.variant.pieces[capturedPiece.kind.value].value,
        Move(enPassant: true) => 100,
        _ => Bishop.defaultPieceValue,
      };

      final attackerValue = switch (move) {
        Move(:final from)
            when from >= Bishop.boardStart &&
                from.value < game.board.length &&
                game.board[from].kind.value < game.variant.pieces.length =>
          game.variant.pieces[game.board[from].kind.value].value,
        _ => Bishop.defaultPieceValue,
      };

      // MVV-LVA: Most Valuable Victim - Least Valuable Attacker
      score += 10000 + (victimValue * 10) - (attackerValue ~/ 10);
    } else if (ply < maxPly && move == _killers[ply][0]) {
      score += 9000;
    } else if (ply < maxPly && move == _killers[ply][1]) {
      score += 8000;
    } else {
      score += _positionalMoveDelta(move);
    }

    if (move.promotion) {
      int promoValue = 800;
      if (move.promoPiece != null &&
          move.promoPiece!.value < game.variant.pieces.length) {
        promoValue = game.variant.pieces[move.promoPiece!.value].value;
      }
      score += 8000 + promoValue;
    }

    if (move.castling) {
      score += 500;
    }

    return score;
  }

  int _positionalMoveDelta(Move move) {
    _ensurePositionalTables();
    final size = game.size;
    final to = move.to;
    if (!size.onBoard(to)) return 0;

    final tables = game.turn == .white ? _whitePst! : _blackPst!;
    if (move is DropMove) {
      final kind = move.piece.value;
      if (kind < tables.length) {
        return tables[kind][size.denseIndex(to)];
      }
      return 0;
    }

    final from = move.from;
    if (!size.onBoard(from)) return 0;
    final sq = game.board[from];
    if (sq.isEmpty) return 0;
    final kind = sq.kind.value;
    if (kind >= tables.length) return 0;
    final pieceTables = sq.colour == .white
        ? _whitePst!
        : (sq.colour == .black ? _blackPst! : null);
    if (pieceTables == null) return 0;
    final table = pieceTables[kind];
    return table[size.denseIndex(to)] - table[size.denseIndex(from)];
  }

  /// Orders [moves] using [scoreMove] to improve alpha-beta pruning efficiency.
  List<Move> orderMoves(List<Move> moves, [Move? hashMove, int ply = 0]) {
    if (moves.length <= 1) return moves;
    final scored = [for (final m in moves) (m, scoreMove(m, hashMove, ply))];
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    return [for (final s in scored) s.$1];
  }
}

class const EngineResult({
  final Move? move,
  final int? eval,
  final int? depth,
}) {
  bool get hasMove => move != null;
}
