part of 'game.dart';

extension GameMovement on Game {
  /// Make a move and modify the game state. Returns true if the move was valid
  /// and made successfully.
  /// [generateMeta] determines whether to generate the `BishopState.moveMeta`
  /// field. Set this to false for more efficient calculations.
  bool makeMove(Move move, [bool generateMeta = true]) {
    BishopState state = this.state;
    SquareContent fromSq = move.from >= Bishop.boardStart
        ? state.board[move.from]
        : Bishop.empty;

    if (variant.hasActionsForEvent(ActionEvent.beforeMove)) {
      state = state.executeActions(
        trigger: ActionTrigger(
          event: ActionEvent.beforeMove,
          variant: variant,
          state: state,
          move: move,
          piece: switch (move.dropPiece) {
            final kind? => .make(kind, state.turn),
            null => fromSq,
          },
        ),
        zobrist: zobrist,
      );
    }

    if (state.invalidMove) return false;

    BishopState? newState;
    if (move is GatingMove) {
      newState = makeGatingMove(state, move);
    } else if (move is StandardMove || move is DropMove) {
      newState = makeStandardMove(state, move);
    } else if (move is PassMove) {
      newState = makePassMove(state, move);
    } else {
      newState = variant.makeCustomMove(
        MoveProcessorParams(state: state, move: move, zobrist: zobrist),
      );
    }
    if (newState == null) return false;

    if (variant.hasActionsForEvent(ActionEvent.afterMove)) {
      newState = newState.executeActions(
        trigger: ActionTrigger(
          event: ActionEvent.afterMove,
          variant: variant,
          state: newState,
          move: move,
          piece: switch (move.promoPiece ?? move.dropPiece) {
            final kind? => .make(kind, state.turn),
            null => fromSq,
          },
        ),
        zobrist: zobrist,
      );
    }

    if (newState.invalidMove) return false;

    final moveMeta = generateMeta
        ? MoveMeta(
            algebraic: toAlgebraic(move),
            formatted: toSan(move),
          )
        : null;
    history.add(newState);
    // todo: move this to before history.add (above) when move generation
    // becomes part of state (i.e. not dependent on current state)
    // probably after dart 3 cos records
    // basically this sucks because methods depend on the state of the game
    // instead of applying to specific states
    if (generateMeta) {
      history.last = newState.copyWith(
        meta: StateMeta(
          variant: variant,
          moveMeta: moveMeta,
          checks: [
            getKingAttackers(Bishop.white),
            getKingAttackers(Bishop.black),
          ],
        ),
      );
    }

    // kind of messy doing it like this, but inCheck depends on the current state
    // maybe that's a case for refactoring some methods into State?
    bool countChecks =
        variant.gameEndConditions[newState.turn.opponent].checkLimit != null;
    if (variant.forbidChecks || countChecks) {
      bool isInCheck = inCheck;
      if (isInCheck) {
        if (countChecks) {
          history.last = newState.copyWith(
            checks: List.from(newState.checks)..[newState.turn.opponent] += 1,
          );
        }
        if (variant.forbidChecks) {
          history.removeLast();
          return false;
        }
      }
    }

    zobrist.incrementHash(newState.hash);
    return true;
  }

  BishopState? makeGatingMove(BishopState state, GatingMove move) {
    BishopState? newState = makeStandardMove(state, move.child);
    if (newState == null) return null;

    List<SquareContent> board = [...newState.board];
    List<Hand> gates = List.generate(
      newState.gates!.length,
      (i) => List.from(newState.gates![i]),
    );
    int hash = newState.hash;
    int fromFile = size.file(move.from);
    if (!(move.child.castling && move.dropOnRookSquare)) {
      // Move piece from gate to board.
      if (variant.gatingMode == GatingMode.flex) {
        gates[turn].remove(move.dropPiece);
      } else if (variant.gatingMode == GatingMode.fixed) {
        gates[turn][fromFile] = .none;
      }
      final dropPiece = SquareContent.make(
        move.dropPiece,
        turn,
        initialState: true,
      );
      hash ^= zobrist.table[move.from][dropPiece.piece.value];
      board[move.from] = dropPiece;
    } else {
      final dropPiece = SquareContent.make(
        move.dropPiece,
        turn,
        initialState: true,
      );
      board[move.child.castlingPieceSquare!] = dropPiece;
      hash ^=
          zobrist.table[move.child.castlingPieceSquare!][dropPiece.piece.value];
    }

    // Remove gated piece from gate
    gates[turn].remove(move.dropPiece);

    return newState.copyWith(
      board: board,
      gates: gates,
      hash: hash,
    );
  }

  BishopState? makeStandardMove(BishopState state, Move move) {
    if (move is! StandardMove && move is! DropMove) {
      return null;
    }
    SquareContent fromSq = move.from >= Bishop.boardStart
        ? state.board[move.from]
        : Bishop.empty;

    List<SquareContent> board = [...state.board];
    if ((move.from != Bishop.hand && !size.onBoard(move.from)) ||
        !size.onBoard(move.to)) {
      return null;
    }

    int hash = state.hash;
    hash ^= zobrist.table[zobrist.turn][Zobrist.meta];
    List<Hand>? hands = state.hands != null
        ? List.generate(state.hands!.length, (i) => List.from(state.hands![i]))
        : null;
    List<List<int>> virginFiles = List.generate(
      state.virginFiles.length,
      (i) => List.from(state.virginFiles[i]),
    );
    List<int> pieces = List.from(state.pieces);
    GameResult? result;

    // TODO: more validation?
    final int fromRank = size.rank(move.from);
    final PieceType fromPiece = variant.pieces[fromSq.kind.value].type;
    if (fromSq.isNotEmpty &&
        (fromSq.colour != state.turn &&
            fromSq.colour != Bishop.neutralPassive)) {
      return null;
    }
    final colour = turn;
    // Remove the moved piece, if this piece came from on the board.
    if (move.from >= Bishop.boardStart) {
      hash ^= zobrist.table[move.from][fromSq.piece.value];
      if (move.promotion) {
        pieces[fromSq.piece.value]--;
      }

      board[move.from] = .empty;

      // Mark the file as touched.
      if ((fromRank == 0 && colour == Bishop.white) ||
          (fromRank == size.v - 1 && colour == Bishop.black)) {
        virginFiles[colour].remove(size.file(move.from));
      }
    }

    // Add captured piece to hand
    if (variant.addCapturesToHand && move.capture) {
      final piece = move.capturedPiece!.hasInternalType
          ? move.capturedPiece!.internalType
          : move.capturedPiece!.kind;
      hands![colour].add(piece);
      pieces[Piece.from(piece, colour).value]++;
    }

    // Remove captured piece from hash and pieces list
    if (move.capture && !move.enPassant) {
      final p = board[move.to].piece;
      hash ^= zobrist.table[move.to][p.value];
      pieces[p.value]--;
    }

    if (!move.castling && !move.promotion) {
      // Move the piece to the new square
      final putPiece = move.from >= Bishop.boardStart
          ? fromSq.setInitialState(false)
          : SquareContent.make(move.dropPiece!, colour);
      hash ^= zobrist.table[move.to][putPiece.piece.value];
      board[move.to] = putPiece;
      // note that it's possible to have a drop move without hands (e.g. duck chess)
      if (move.from == Bishop.hand) hands?[colour].remove(move.dropPiece!);
    } else if (move.promotion) {
      // Place the promoted piece
      board[move.to] = .make(
        move.promoPiece!,
        state.turn,
        internalType: fromSq.kind,
      );
      hash ^= zobrist.table[move.to][board[move.to].piece.value];
      pieces[board[move.to].piece.value]++;
    }
    // Manage halfmove counter
    int halfMoves = state.halfMoves;
    if (move.capture || fromPiece.promoOptions.canPromote) {
      halfMoves = 0;
    } else {
      halfMoves++;
    }

    CastlingRights castlingRights = state.castlingRights;
    List<int> royalSquares = List.from(state.royalSquares);
    List<int> castlingSquares = List.from(state.castlingSquares);

    if (move.enPassant) {
      // Remove the captured ep piece
      int captureSq =
          state.move?.to ??
          (move.to + Bishop.playerDirection[colour.opponent] * size.north);
      hash ^= zobrist.table[captureSq][board[captureSq].piece.value];
      pieces[board[captureSq].piece.value]--;
      board[captureSq] = .empty;
    }

    int? epSquare;
    if (move.setEnPassant) {
      // Set the new ep square
      int dir = (move.to - move.from) ~/ 2;
      epSquare = move.from + dir;
      hash ^= zobrist.table[epSquare][Zobrist.meta];
    } else {
      epSquare = null;
    }
    if (state.epSquare != null) {
      // XOR the old ep square away from the hash
      hash ^= zobrist.table[state.epSquare!][Zobrist.meta];
    }

    if (move.castling) {
      move = move as StandardMove;
      final castlingDir = move.castlingDir!;
      final castlingFile = switch (castlingDir) {
        .kingside => variant.castlingOptions.kTarget!,
        .queenside => variant.castlingOptions.qTarget!,
      };
      int rookFile = switch (castlingDir) {
        .kingside => castlingFile - 1,
        .queenside => castlingFile + 1,
      };
      int rookSq = size.square(rookFile, fromRank);
      int castlingSq = size.square(castlingFile, fromRank);
      final rook = board[move.castlingPieceSquare!];
      hash ^= zobrist.table[move.castlingPieceSquare!][rook.piece.value];
      if (board[castlingSq].isNotEmpty) {
        hash ^= zobrist.table[castlingSq][board[castlingSq].piece.value];
      }
      hash ^= zobrist.table[castlingSq][fromSq.piece.value];
      if (board[rookSq].isNotEmpty) {
        hash ^= zobrist.table[rookSq][board[rookSq].piece.value];
      }
      hash ^= zobrist.table[rookSq][rook.piece.value];
      board[move.castlingPieceSquare!] = .empty;
      board[castlingSq] = fromSq.setInitialState(false);
      board[rookSq] = rook;
      castlingRights = castlingRights.remove(colour);
      castlingSquares[colour] = castlingSq;
      if (fromPiece.royal) {
        royalSquares[colour] = castlingSq;
      }
    } else if (fromPiece.royal || fromPiece.castling) {
      // Royal or castling piece moved, but it wasn't castling.
      if (fromPiece.castling) {
        castlingRights = castlingRights.remove(colour);
        castlingSquares[colour] = move.to;
      }
      if (fromPiece.royal) {
        royalSquares[colour] = move.to;
      }
    } else {
      // If the player's rook moved, remove relevant castling rights
      if (fromSq.kind == variant.rookPiece) {
        int fromFile = size.file(move.from);
        bool onFirstRank = size.rank(move.from) == size.firstRank(colour);
        CastlingRights ks = colour == Bishop.white ? .wk : .bk;
        CastlingRights qs = colour == Bishop.white ? .wq : .bq;
        if (fromFile == castlingTargetK &&
            onFirstRank &&
            castlingRights.has(ks)) {
          castlingRights = castlingRights.flip(ks);
        } else if (fromFile == castlingTargetQ &&
            onFirstRank &&
            castlingRights.has(qs)) {
          castlingRights = castlingRights.flip(qs);
        }
      }
      // If the opponent's rook was captured, remove relevant castling rights.
      if (move.capture && move.capturedPiece!.kind == variant.rookPiece) {
        // rook captured
        int toFile = size.file(move.to);
        final opponent = colour.opponent;
        bool onFirstRank = size.rank(move.to) == size.firstRank(opponent);
        CastlingRights ks = opponent == .white ? .wk : .bk;
        CastlingRights qs = opponent == .white ? .wq : .bq;
        if (toFile == castlingTargetK &&
            onFirstRank &&
            castlingRights.has(ks)) {
          castlingRights = castlingRights.flip(ks);
        } else if (toFile == castlingTargetQ &&
            onFirstRank &&
            castlingRights.has(qs)) {
          castlingRights = castlingRights.flip(qs);
        }
      }
    }
    // If the opponent's castling piece was captured.
    if (move.capture && move.capturedPiece!.kind == variant.castlingPiece) {
      castlingRights = castlingRights.remove(colour.opponent);
    }
    if (castlingRights != state.castlingRights) {
      hash ^= zobrist.table[zobrist.castling][state.castlingRights.value];
      hash ^= zobrist.table[zobrist.castling][castlingRights.value];
    }
    if (variant.hasWinRegions) {
      final p = board[move.to].piece;
      if (variant.pieceHasWinRegions(p) && variant.inWinRegion(p, move.to)) {
        result = WonGameEnteredRegion(winner: state.turn, square: move.to);
      }
    }

    BishopState newState = BishopState(
      board: board,
      move: move,
      turn: state.turn.opponent,
      halfMoves: halfMoves,
      fullMoves: state.turn == Bishop.black
          ? state.fullMoves + 1
          : state.fullMoves,
      castlingRights: castlingRights,
      royalSquares: royalSquares,
      castlingSquares: castlingSquares,
      virginFiles: virginFiles,
      epSquare: epSquare,
      hash: hash,
      hands: hands,
      gates: state.gates,
      pieces: pieces,
      checks: List.from(state.checks),
      result: result,
    );
    return newState;
  }

  BishopState? makePassMove(BishopState state, PassMove move) {
    int hash = state.hash;
    hash ^= zobrist.table[zobrist.turn][Zobrist.meta];

    return state.copyWith(
      move: move,
      turn: state.turn.opponent,
      hash: hash,
    );
  }

  /// Revert to the previous state in [history] and undoes the move that was last made.
  /// Returns the move that was undone.
  Move? undo() {
    if (history.length == 1) return null;
    BishopState lastState = history.removeLast();
    Move move = lastState.move!;
    zobrist.decrementHash(lastState.hash);
    return move;
  }
}
