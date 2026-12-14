import 'package:bishop/bishop.dart';
import 'package:test/test.dart';

void main() {
  group('Killer Move Heuristic', () {
    late Game game;
    late Engine engine;

    setUp(() {
      game = Game();
      engine = Engine(game: game);
    });

    test('Initial killer moves table is empty', () {
      for (int ply = 0; ply < Engine.maxPly; ply++) {
        expect(engine.killersFor(ply), equals([null, null]));
      }
    });

    test('orderMoves prioritizes killer moves over standard quiet moves', () {
      final moves = game.generateLegalMoves();
      final e2e4 = moves.firstWhere(
        (m) => game.toAlgebraic(m) == 'e2e4',
      );
      final d2d4 = moves.firstWhere(
        (m) => game.toAlgebraic(m) == 'd2d4',
      );
      final g1f3 = moves.firstWhere(
        (m) => game.toAlgebraic(m) == 'g1f3',
      );

      // Initially at ply 0 (no killers active; quiet moves use PST delta)
      expect(engine.scoreMove(e2e4, null, 0), lessThan(8000));

      // Store d2d4 first, then e2e4 to test slot shifting:
      // e2e4 becomes Killer 1 (slot 0), d2d4 becomes Killer 2 (slot 1)
      engine.storeKiller(1, d2d4);
      engine.storeKiller(1, e2e4);

      expect(engine.scoreMove(e2e4, null, 1), equals(9000));
      expect(engine.scoreMove(d2d4, null, 1), equals(8000));
      expect(engine.scoreMove(g1f3, null, 1), lessThan(8000));

      final ordered = engine.orderMoves(moves, null, 1);
      expect(ordered.first, equals(e2e4));
      expect(ordered[1], equals(d2d4));
    });

    test(
      'Killer move table stores up to 2 distinct quiet moves per ply',
      () async {
        // Search a position where quiet moves cause cutoffs
        final tacticalGame = Game(
          fen: 'r1bqk2r/pppp1ppp/2n5/4p3/1b2P3/2NP1N2/PPP2PPP/R1BQKB1R w KQkq - 1 5',
        );
        final eng = Engine(game: tacticalGame);
        await eng.search(maxDepth: 3);

        // Verify that after search, killers exist and are quiet moves
        bool foundKiller = false;
        for (int ply = 0; ply < Engine.maxPly; ply++) {
          final killers = eng.killersFor(ply);
          for (final k in killers) {
            if (k != null) {
              foundKiller = true;
              expect(k.capture, isFalse, reason: 'Killers must be quiet moves');
            }
          }
        }
        expect(
          foundKiller,
          isTrue,
          reason: 'Search should have populated killer moves',
        );
      },
    );

    test('clearKillers resets all entries to null', () async {
      final tacticalGame = Game(
        fen: 'r1bqk2r/pppp1ppp/2n5/4p3/1b2P3/2NP1N2/PPP2PPP/R1BQKB1R w KQkq - 1 5',
      );
      final eng = Engine(game: tacticalGame);
      await eng.search(maxDepth: 3);

      eng.clearKillers();
      for (int ply = 0; ply < Engine.maxPly; ply++) {
        expect(eng.killersFor(ply), equals([null, null]));
      }
    });

    test(
      'Killers rank below captures and hash move, but above regular quiet moves',
      () {
        final capGame = Game(
          fen: 'rnbqkbnr/ppp1pppp/8/3p4/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2',
        );
        final eng = Engine(game: capGame);
        final moves = capGame.generateLegalMoves();

        final captureMove = moves.firstWhere((m) => m.capture); // exd5
        final quietMove = moves.firstWhere(
          (m) => !m.capture && !m.castling && capGame.toAlgebraic(m) == 'g1f3',
        );
        final anotherQuiet = moves.firstWhere(
          (m) => !m.capture && !m.castling && capGame.toAlgebraic(m) == 'b1c3',
        );

        // Store quietMove as Killer 1 at ply 2
        eng.storeKiller(2, quietMove);

        final hashScore = eng.scoreMove(quietMove, quietMove, 2);
        final captureScore = eng.scoreMove(captureMove, null, 2);
        final killerScore = eng.scoreMove(quietMove, null, 2);
        final baseQuietScore = eng.scoreMove(anotherQuiet, null, 2);

        expect(hashScore, equals(100000));
        expect(captureScore, greaterThan(10000));
        expect(killerScore, equals(9000));
        expect(baseQuietScore, lessThan(8000));

        expect(hashScore, greaterThan(captureScore));
        expect(captureScore, greaterThan(killerScore));
        expect(killerScore, greaterThan(baseQuietScore));
      },
    );

    test('Engine finds checkmate with killer heuristic active', () async {
      // Mate in 1: Scholar's mate position
      final mateGame = Game(
        fen: 'r1bqkb1r/pppp1ppp/2n5/4p3/2B1n3/5Q2/PPPP1PPP/RNB1K1NR w KQkq - 0 5',
      );
      final eng = Engine(game: mateGame);
      final result = await eng.search(maxDepth: 2);

      expect(result.hasMove, isTrue);
      expect(mateGame.toAlgebraic(result.move!), 'f3f7');
    });
  });

  group('Game.evaluate parity', () {
    int referenceEvaluate(Game game, Colour player) {
      int eval = 0;
      for (int i = 0; i < game.size.numIndices; i++) {
        final sq = SquareIndex(i);
        if (!game.size.onBoard(sq)) continue;
        final square = game.board[sq];
        if (square.isNotEmpty) {
          final colour = square.colour;
          final type = square.kind;
          final value = game.variant.pieces[type.value].value;
          if (colour == player) {
            eval += value;
          } else {
            eval -= value;
          }
        }
      }
      if (game.variant.handsEnabled) {
        eval += game.state.hands![player].fold<int>(
          0,
          (p, e) =>
              p + game.variant.pieces[e.value].value + Bishop.handBonusValue,
        );
        eval -= game.state.hands![player.opponent].fold<int>(
          0,
          (p, e) =>
              p + game.variant.pieces[e.value].value + Bishop.handBonusValue,
        );
      }
      return eval;
    }

    void expectEvalParity(Game g, {String? reason}) {
      expect(
        g.evaluate(Bishop.white),
        equals(referenceEvaluate(g, Bishop.white)),
        reason: reason != null ? '$reason (white)' : null,
      );
      expect(
        g.evaluate(Bishop.black),
        equals(referenceEvaluate(g, Bishop.black)),
        reason: reason != null ? '$reason (black)' : null,
      );
    }

    test('Standard chess positions, en passant, and promotions', () {
      for (final fen in [
        'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
        'r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1',
        '8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1',
      ]) {
        final g = Game(fen: fen);
        expectEvalParity(g, reason: fen);
      }

      // En passant capture
      final epGame = Game(
        fen: 'rnbqkbnr/pp1pppp1/7p/2pP4/8/8/PPP1PPPP/RNBQKBNR w KQkq c6 0 3',
      );
      expectEvalParity(epGame, reason: 'before ep');
      expect(epGame.makeMoveString('d5c6'), isTrue);
      expectEvalParity(epGame, reason: 'after ep');
      epGame.undo();
      expectEvalParity(epGame, reason: 'after ep undo');

      // Pawn promotions and undo
      final promoGame = Game(fen: '8/4P3/8/8/8/8/k7/4K3 w - - 0 1');
      expectEvalParity(promoGame, reason: 'before promo');
      expect(promoGame.makeMoveString('e7e8q'), isTrue);
      expectEvalParity(promoGame, reason: 'after Q promo');
      promoGame.undo();
      expectEvalParity(promoGame, reason: 'after promo undo');
      expect(promoGame.makeMoveString('e7e8n'), isTrue);
      expectEvalParity(promoGame, reason: 'after N promo');
    });

    test('Crazyhouse hands, drops, and promoted captures', () {
      final zhFenGame = Game(
        variant: Variant.crazyhouse(),
        fen: 'r2qk2n/2p5/2b1ppb1/pp1pP1Bn/7p/5P2/PPPP2PP/RNB2RK1[RNqp] w q - 0 31',
      );
      expectEvalParity(zhFenGame, reason: 'crazyhouse midgame with hands');

      final zhGame = Game(variant: Variant.crazyhouse());
      expect(
        zhGame.makeMultipleMoves([
          'e2e4',
          'd7d5',
          'e4d5',
          'd8d5',
          'b1c3',
          'd5d8',
        ]),
        equals(6),
      );
      expectEvalParity(zhGame, reason: 'crazyhouse after capture into hand');
      expect(zhGame.makeMoveString('p@e5'), isTrue);
      expectEvalParity(zhGame, reason: 'crazyhouse after drop');
      zhGame.undo();
      expectEvalParity(zhGame, reason: 'crazyhouse after drop undo');

      // Promoted pawn capture into hand
      final promoCapGame = Game(
        variant: Variant.crazyhouse(),
        fen: '4k2r/6P1/5b2/8/8/8/8/4K3 w k - 0 1',
      );
      expect(promoCapGame.makeMultipleMoves(['g7h8q', 'f6h8']), equals(2));
      expectEvalParity(promoCapGame, reason: 'crazyhouse promoted capture');
    });

    test('Seirawan flex gates and Musketeer fixed gates', () {
      final seirawan = Game(variant: CommonVariants.seirawan());
      expectEvalParity(seirawan, reason: 'seirawan start with full gates');
      expect(seirawan.makeMoveString('b1a3/h'), isTrue);
      expectEvalParity(seirawan, reason: 'seirawan after gating h');
      seirawan.undo();
      expectEvalParity(seirawan, reason: 'seirawan after gating undo');

      final seirawanCastle = Game(
        variant: CommonVariants.seirawan(),
        fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQK2R[HEhe] w KQkqABCDEFGHabcdefgh - 0 1',
      );
      expectEvalParity(seirawanCastle, reason: 'seirawan before castle gate');
      expect(seirawanCastle.makeMoveString('e1g1/ee1'), isTrue);
      expectEvalParity(seirawanCastle, reason: 'seirawan after castle gate');

      final musketeer = Game(
        variant: Musketeer.variant(),
        fen: '1a6/rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR/1A6 w KQkq - 0 1',
      );
      expectEvalParity(musketeer, reason: 'musketeer before fixed gate');
      expect(musketeer.makeMoveString('b1c3'), isTrue);
      expectEvalParity(musketeer, reason: 'musketeer after fixed gate');
    });

    test(
      'Atomic explosions, neutral pieces, custom values, antichess, Capablanca',
      () {
        final atomic = Game(
          variant: Variant.atomic(),
          fen: '4k3/8/1nn5/2pp4/4P3/8/8/4K3 w - - 0 1',
        );
        expectEvalParity(atomic, reason: 'atomic before explosion');
        expect(atomic.makeMoveString('e4d5'), isTrue);
        expectEvalParity(atomic, reason: 'atomic after explosion');
        atomic.undo();
        expectEvalParity(atomic, reason: 'atomic after undo');

        final neutralVariant = Variant.standard().withPiece(
          '*',
          PieceType.fromBetza('W', value: 150),
        );
        final neutralGame = Game(
          variant: neutralVariant,
          fen: '4k3/8/8/3*4/8/8/8/4K3 w - - 0 1',
        );
        expectEvalParity(neutralGame, reason: 'non-zero neutral piece');
        expect(neutralGame.evaluate(Bishop.white), equals(-150));
        expect(neutralGame.evaluate(Bishop.black), equals(-150));

        final andernach = Game(variant: MiscVariants.andernach());
        expect(
          andernach.makeMultipleMoves(['e2e4', 'd7d5', 'e4d5']),
          equals(3),
        );
        expectEvalParity(andernach, reason: 'andernach after ownership flip');

        final customValues = Game(
          variant: Variant.standard().copyWith(
            pieceValues: {'P': 250, 'N': 350},
          ),
          fen: 'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1',
        );
        expectEvalParity(customValues, reason: 'custom pieceValues');

        final antichess = Game(
          variant: CommonVariants.antichess(),
          fen: 'rnbqkbnr/ppp1pppp/8/3p4/4P3/8/PPPP1PPP/RNBQKBNR w - - 0 2',
        );
        expectEvalParity(antichess, reason: 'antichess inverted values');
        expect(antichess.makeMoveString('e4d5'), isTrue);
        expectEvalParity(antichess, reason: 'antichess after capture');

        final capaStart = Game(variant: Variant.capablanca());
        expectEvalParity(capaStart, reason: 'capablanca start');
        final capaMid = Game(
          variant: Variant.capablanca(),
          fen: 'r1abqkbcnr/pppppppppp/2n7/10/4P5/2N7/PPPP1PPPPP/R1ABQKBCNR w KQkq - 0 2',
        );
        expectEvalParity(capaMid, reason: 'capablanca midgame');
      },
    );
  });

  group('GameEndings & Engine search correctness', () {
    test('hasLegalMoves and result handle checkmate, stalemate, and 50-move precedence', () {
      final mateGame = Game(fen: 'k7/2K5/8/8/8/8/8/1R6 w - - 0 1');
      expect(mateGame.hasLegalMoves, isTrue);
      expect(mateGame.makeMoveString('b1a1'), isTrue);
      expect(mateGame.hasLegalMoves, isFalse);
      expect(mateGame.checkmate, isTrue);
      expect(mateGame.stalemate, isFalse);
      expect(mateGame.result, isA<WonGameCheckmate>());
      expect(
        (mateGame.result as WonGameCheckmate).winner,
        equals(Bishop.white),
      );

      // Checkmate takes precedence over 50-move rule
      final mateAt100 = Game(fen: 'k7/2K5/8/8/8/8/8/1R6 w - - 100 60');
      expect(mateAt100.makeMoveString('b1a1'), isTrue);
      expect(mateAt100.result, isA<WonGameCheckmate>());

      // Stalemate draw
      final staleDraw = Game(fen: 'k7/8/8/1Q6/8/4K3/8/8 w - - 0 1');
      expect(staleDraw.makeMoveString('b5b6'), isTrue);
      expect(staleDraw.hasLegalMoves, isFalse);
      expect(staleDraw.checkmate, isFalse);
      expect(staleDraw.stalemate, isTrue);
      expect(staleDraw.result, isA<DrawnGameStalemate>());

      // Stalemate win & stalemate lose variants
      final staleWinVariant = Variant.standard().copyWith(
        gameEndConditions: GameEndConditionSet.symmetric(
          const GameEndConditions(stalemate: EndType.win),
        ),
      );
      final staleWinGame = Game(
        variant: staleWinVariant,
        fen: 'k7/8/1Q6/8/8/4K3/8/8 b - - 0 1',
      );
      expect(staleWinGame.hasLegalMoves, isFalse);
      expect(staleWinGame.result, isA<WonGameStalemate>());
      expect(
        (staleWinGame.result as WonGameStalemate).winner,
        equals(Bishop.black),
      );

      final staleLoseVariant = Variant.standard().copyWith(
        gameEndConditions: GameEndConditionSet.symmetric(
          const GameEndConditions(stalemate: EndType.lose),
        ),
      );
      final staleLoseGame = Game(
        variant: staleLoseVariant,
        fen: 'k7/8/1Q6/8/8/4K3/8/8 b - - 0 1',
      );
      expect(staleLoseGame.result, isA<WonGameStalemate>());
      expect(
        (staleLoseGame.result as WonGameStalemate).winner,
        equals(Bishop.white),
      );
    });

    test(
      'hasLegalMoves and result handle check limit, elimination, forced capture, and draws',
      () {
        // Three-check check limit
        final threeCheck = Game(
          variant: CommonVariants.threeCheck(),
          fen: '4k3/8/8/8/8/8/8/3R3K w - - 0 1',
        );
        expect(
          threeCheck.makeMultipleMoves([
            'd1d8',
            'e8f7',
            'd8f8',
            'f7g6',
            'f8g8',
          ]),
          equals(5),
        );
        expect(threeCheck.checkLimitMet, isTrue);
        expect(threeCheck.result, isA<WonGameCheckLimit>());
        expect(
          (threeCheck.result as WonGameCheckLimit).winner,
          equals(Bishop.white),
        );

        // Elimination (Antichess: losing all pieces wins!)
        final elimGame = Game(
          variant: CommonVariants.antichess(),
          fen: '8/8/8/8/4p3/3P4/8/8 w - - 0 1',
        );
        expect(elimGame.hasLegalMoves, isTrue);
        expect(elimGame.makeMoveString('d3e4'), isTrue);
        expect(elimGame.eliminated, isTrue);
        expect(elimGame.result, isA<WonGameElimination>());
        expect(
          (elimGame.result as WonGameElimination).winner,
          equals(Bishop.black),
        );

        // Forced capture in Antichess
        final forcedCap = Game(
          variant: CommonVariants.antichess(),
          fen: 'rnbqkbnr/ppp1pppp/8/3p4/4P3/8/PPPP1PPP/RNBQKBNR w - - 0 2',
        );
        expect(forcedCap.hasLegalMoves, isTrue);
        expect(forcedCap.generateLegalMoves().length, equals(1));

        // Insufficient material draw
        final insuff = Game(fen: '4k3/8/8/8/8/8/8/4K3 w - - 0 1');
        expect(insuff.hasLegalMoves, isTrue);
        expect(insuff.insufficientMaterial, isTrue);
        expect(insuff.result, isA<DrawnGameInsufficientMaterial>());

        // Repetition draw
        final repGame = Game();
        expect(
          repGame.makeMultipleMoves([
            'g1f3',
            'g8f6',
            'f3g1',
            'f6g8',
            'g1f3',
            'g8f6',
            'f3g1',
            'f6g8',
          ]),
          equals(8),
        );
        expect(repGame.repetition, isTrue);
        expect(repGame.result, isA<DrawnGameRepetition>());
      },
    );

    test('Engine.search finds forced mate in 2', () async {
      final mateIn2 = Game(
        fen: '2r3k1/5ppp/8/1Q6/8/8/8/4R1K1 w - - 0 1',
      );
      final eng = Engine(game: mateIn2);
      final res = await eng.search(maxDepth: 4);

      expect(res.hasMove, isTrue);
      expect(mateIn2.toAlgebraic(res.move!), anyOf('e1e8', 'b5e8'));
      expect(res.eval, equals(Bishop.mateUpper - 3));
    });

    test(
      'Engine.search respects stalemate win vs lose end conditions',
      () async {
        const fen = '7k/7P/5K2/8/8/8/8/8 w - - 0 1';

        // Stalemating Black wins for White when stalemate: EndType.lose
        final loseStaleVariant = Variant.standard().copyWith(
          gameEndConditions: GameEndConditionSet.symmetric(
            const GameEndConditions(stalemate: EndType.lose),
          ),
        );
        final loseStaleGame = Game(variant: loseStaleVariant, fen: fen);
        final loseEng = Engine(game: loseStaleGame);
        final loseRes = await loseEng.search(maxDepth: 2);
        expect(loseRes.hasMove, isTrue);
        expect(loseRes.eval, equals(Bishop.mateUpper - 1));
        loseStaleGame.makeMove(loseRes.move!);
        expect(loseStaleGame.stalemate, isTrue);

        // Stalemating Black loses for White when stalemate: EndType.win
        final winStaleVariant = Variant.standard().copyWith(
          gameEndConditions: GameEndConditionSet.symmetric(
            const GameEndConditions(stalemate: EndType.win),
          ),
        );
        final winStaleGame = Game(variant: winStaleVariant, fen: fen);
        final winEng = Engine(game: winStaleGame);
        final winRes = await winEng.search(maxDepth: 2);
        expect(winRes.hasMove, isTrue);
        expect(winRes.eval, greaterThan(-Bishop.mateUpper));
        winStaleGame.makeMove(winRes.move!);
        expect(winStaleGame.stalemate, isFalse);
      },
    );

    test('Engine.search recognizes repetition draw in search', () async {
      // Black is down a Rook (-500) and can force a 3-fold repetition with d8e8
      final repSearchGame = Game(fen: '4k3/8/8/8/8/8/3R4/4K3 w - - 0 1');
      expect(
        repSearchGame.makeMultipleMoves([
          'd2e2',
          'e8d8',
          'e2d2',
          'd8e8',
          'd2e2',
          'e8d8',
          'e2d2',
        ]),
        equals(7),
      );
      final eng = Engine(game: repSearchGame);
      final res = await eng.search(maxDepth: 2);
      expect(res.hasMove, isTrue);
      expect(repSearchGame.toAlgebraic(res.move!), equals('d8e8'));
      expect(res.eval, equals(0));
    });

    test('Engine.search returns legal moves across variants', () async {
      for (final g in [
        Game(variant: Variant.crazyhouse()),
        Game(variant: CommonVariants.seirawan()),
        Game(variant: Variant.capablanca()),
      ]) {
        final eng = Engine(game: g);
        final res = await eng.search(maxDepth: 2);
        expect(res.hasMove, isTrue, reason: g.variant.name);
        expect(
          g.generateLegalMoves().map(g.toAlgebraic),
          contains(g.toAlgebraic(res.move!)),
          reason: g.variant.name,
        );
        expect(g.makeMove(res.move!), isTrue, reason: g.variant.name);
      }
    });
  });

  group('Engine custom evaluation', () {
    test(
      'custom evaluator callback controls move selection with correct sign',
      () async {
        // White is up a pawn (+100); default eval is +100 for all quiet moves.
        const fen = '4k3/8/8/8/8/8/4P3/4K3 w - - 0 1';

        // Positive bonus for White on e4 should pick e2e4 at both odd and even depths.
        for (final maxDepth in [2, 3]) {
          final game = Game(fen: fen);
          final targetSq = game.size.square(Bishop.fileE, Bishop.rank4);
          final eng = Engine(
            game: game,
            evaluator: (g, player) =>
                g.evaluate(player) +
                _whitePawnSquareBonus(g, player, targetSq, 500),
          );
          final res = await eng.search(maxDepth: maxDepth);
          expect(res.hasMove, isTrue);
          expect(game.toAlgebraic(res.move!), equals('e2e4'));
          expect(res.eval, equals(600));
        }

        // Positive bonus for White on e3 should pick e2e3 instead.
        for (final maxDepth in [2, 3]) {
          final game = Game(fen: fen);
          final targetSq = game.size.square(Bishop.fileE, Bishop.rank3);
          final eng = Engine(
            game: game,
            evaluator: (g, player) =>
                g.evaluate(player) +
                _whitePawnSquareBonus(g, player, targetSq, 500),
          );
          final res = await eng.search(maxDepth: maxDepth);
          expect(res.hasMove, isTrue);
          expect(game.toAlgebraic(res.move!), equals('e2e3'));
          expect(res.eval, equals(600));
        }
      },
    );

    test(
      'subclassing Engine and overriding evaluate changes move selection',
      () async {
        const fen = '4k3/8/8/8/8/8/4P3/4K3 w - - 0 1';
        for (final maxDepth in [2, 3]) {
          final game = Game(fen: fen);
          final eng = _PreferSquareEngine(
            game: game,
            preferredSquare: game.size.square(Bishop.fileE, Bishop.rank3),
            bonus: 400,
          );
          final res = await eng.search(maxDepth: maxDepth);
          expect(res.hasMove, isTrue);
          expect(game.toAlgebraic(res.move!), equals('e2e3'));
          expect(res.eval, equals(500));
        }
      },
    );
  });

  group('Engine positional evaluation', () {
    test('evaluateMaterial delegates to pure material Game.evaluate', () {
      final g = Game(
        fen: 'r1bqk2r/pppp1ppp/2n5/4p3/1b2P3/2NP1N2/PPP2PPP/R1BQKB1R w KQkq - 1 5',
      );
      final eng = Engine(game: g);
      expect(eng.evaluateMaterial(Bishop.white), equals(g.evaluate(Bishop.white)));
      expect(eng.evaluateMaterial(Bishop.black), equals(g.evaluate(Bishop.black)));
      expect(
        eng.evaluate(Bishop.white),
        equals(
          eng.evaluateMaterial(Bishop.white) +
              eng.evaluatePositional(Bishop.white),
        ),
      );
    });

    test('symmetric start positions evaluate to 0 across variants', () {
      for (final variant in [
        Variant.standard(),
        Variant.capablanca(),
        Variant.mini(),
        Xiangqi.xiangqi(),
      ]) {
        final g = Game(variant: variant);
        final eng = Engine(game: g);
        expect(
          eng.evaluatePositional(Bishop.white),
          equals(0),
          reason: '${variant.name} (white)',
        );
        expect(
          eng.evaluatePositional(Bishop.black),
          equals(0),
          reason: '${variant.name} (black)',
        );
      }
    });

    test('evaluatePositional is anti-symmetric and rewards centralization and advancement', () {
      // Centralized knight vs corner knight
      final centerKnight = Game(fen: '4k3/8/8/8/4N3/8/8/4K3 w - - 0 1');
      final cornerKnight = Game(fen: '4k3/8/8/8/8/8/8/N3K3 w - - 0 1');
      final centerEng = Engine(game: centerKnight);
      final cornerEng = Engine(game: cornerKnight);

      expect(
        centerEng.evaluatePositional(Bishop.white),
        greaterThan(cornerEng.evaluatePositional(Bishop.white)),
      );
      expect(
        centerEng.evaluatePositional(Bishop.white),
        equals(-centerEng.evaluatePositional(Bishop.black)),
      );

      // Advanced pawn vs starting-rank pawn
      final advancedPawn = Game(fen: '4k3/4P3/8/8/8/8/8/4K3 w - - 0 1');
      final homePawn = Game(fen: '4k3/8/8/8/8/8/4P3/4K3 w - - 0 1');
      expect(
        Engine(game: advancedPawn).evaluatePositional(Bishop.white),
        greaterThan(Engine(game: homePawn).evaluatePositional(Bishop.white)),
      );

      // Royal-only board evaluates to 0 regardless of king placement
      final kingsOnly = Game(fen: '8/8/8/4K3/8/8/8/k7 w - - 0 1');
      expect(Engine(game: kingsOnly).evaluatePositional(Bishop.white), equals(0));
    });

    test('Antichess inverts positional bonus due to negative piece values', () {
      final centerKnight = Game(
        variant: CommonVariants.antichess(),
        fen: '8/8/8/8/4N3/8/8/8 w - - 0 1',
      );
      final cornerKnight = Game(
        variant: CommonVariants.antichess(),
        fen: '8/8/8/8/8/8/8/N7 w - - 0 1',
      );
      expect(
        Engine(game: centerKnight).evaluatePositional(Bishop.white),
        lessThan(Engine(game: cornerKnight).evaluatePositional(Bishop.white)),
      );
    });

    test('opening search prefers central development over rim pawn push', () async {
      final g = Game();
      final eng = Engine(game: g);
      final res = await eng.search(maxDepth: 2);
      expect(res.hasMove, isTrue);
      final move = g.toAlgebraic(res.move!);
      expect(move, isNot(equals('a2a3')));
      expect(move, isNot(equals('h2h3')));
      expect(move, anyOf('e2e4', 'd2d4', 'c2c4', 'f2f4', 'g1f3', 'b1c3'));
    });

    test('recomputes positional tables when engine.game switches variants', () {
      final eng = Engine(game: Game());
      expect(eng.evaluatePositional(Bishop.white), equals(0));

      eng.game = Game(variant: Variant.capablanca());
      expect(eng.evaluatePositional(Bishop.white), equals(0));
      expect(eng.game.makeMoveString('e2e4'), isTrue);
      expect(eng.evaluatePositional(Bishop.white), greaterThan(0));
    });

    test('scoreMove orders central quiet moves ahead of rim quiet moves', () {
      final g = Game();
      final eng = Engine(game: g);
      final moves = g.generateLegalMoves();
      final e2e4 = moves.firstWhere((m) => g.toAlgebraic(m) == 'e2e4');
      final a2a3 = moves.firstWhere((m) => g.toAlgebraic(m) == 'a2a3');
      final g1f3 = moves.firstWhere((m) => g.toAlgebraic(m) == 'g1f3');
      final g1h3 = moves.firstWhere((m) => g.toAlgebraic(m) == 'g1h3');

      expect(eng.scoreMove(e2e4), greaterThan(eng.scoreMove(a2a3)));
      expect(eng.scoreMove(g1f3), greaterThan(eng.scoreMove(g1h3)));
    });
  });

  group('Ply-adjusted mate scores & TT mate normalization', () {
    test(
      'Engine prefers faster forced mate (mate-in-1 over mate-in-2 capture)',
      () async {
        // White has mate-in-2 via captures e1xe8+ or f7xe8+ (ordered first by MVV-LVA),
        // and a quiet mate-in-1 via f7g8#.
        final game = Game(
          fen: '2r1n2k/5Qpp/5N2/8/8/8/8/4R1K1 w - - 0 1',
        );
        final eng = Engine(game: game);
        final res = await eng.search(maxDepth: 4);

        expect(res.hasMove, isTrue);
        expect(game.toAlgebraic(res.move!), equals('f7g8'));
        expect(res.eval, equals(Bishop.mateUpper - 1));
        expect(res.eval, greaterThanOrEqualTo(Bishop.mateLower));
        expect(res.eval, lessThan(Bishop.mateUpper));
      },
    );

    test(
      'Engine delays a forced loss (prefers mate-in-2 loss over mate-in-1 loss)',
      () async {
        // White is in check and has exactly two legal moves (c5 bishop guards g1):
        // - h3g1 allows immediate mate-in-1 (a1xg1#) -> -mateUpper + 2
        // - b4b1 interposes, delaying mate to 2 moves (a1xb1+ h3g1 b1xg1#) -> -mateUpper + 4
        final game = Game(
          fen: '6k1/8/8/2b5/1R6/7N/6PP/r6K w - - 0 1',
        );
        final eng = Engine(game: game);
        final res = await eng.search(maxDepth: 5);

        expect(res.hasMove, isTrue);
        expect(game.toAlgebraic(res.move!), equals('b4b1'));
        expect(res.eval, equals(-Bishop.mateUpper + 4));
        expect(res.eval, lessThanOrEqualTo(-Bishop.mateLower));
        expect(res.eval, greaterThan(-Bishop.mateUpper));
      },
    );

    test(
      'Transposition Table normalizes mate scores consistently across plies',
      () async {
        // Warm TT from a mate-in-1-for-Black position at root (ply 0),
        // then probe that same position at ply 2 in a parent search.
        final sharedTT = TranspositionTable();
        const childFen = '6k1/8/8/2b5/8/7N/6PP/1r5K w - - 0 2';
        const parentFen = '6k1/8/8/2b5/1R6/7N/6PP/r6K w - - 0 1';

        final childGame = Game(fen: childFen);
        final childHash = childGame.state.hash;
        final childEng = Engine(game: childGame, tt: sharedTT);
        final childRes = await childEng.search(maxDepth: 3);
        expect(childRes.eval, equals(-Bishop.mateUpper + 2));

        final cachedChild = sharedTT.get(childHash);
        expect(cachedChild, isNotNull);
        expect(cachedChild!.value, equals(-Bishop.mateUpper + 2));
        expect(cachedChild.value.abs(), lessThanOrEqualTo(Bishop.mateUpper));

        // Searching the parent with the warmed TT hits childHash at ply 2
        // and must adjust the score to -Bishop.mateUpper + 4 (not +2).
        final parentWithShared = Game(fen: parentFen);
        final parentSharedRes = await Engine(
          game: parentWithShared,
          tt: sharedTT,
        ).search(maxDepth: 4);

        final parentFresh = Game(fen: parentFen);
        final parentFreshRes = await Engine(
          game: parentFresh,
        ).search(maxDepth: 5);

        expect(
          parentWithShared.toAlgebraic(parentSharedRes.move!),
          equals('b4b1'),
        );
        expect(parentSharedRes.eval, equals(parentFreshRes.eval));
        expect(parentSharedRes.eval, equals(-Bishop.mateUpper + 4));

        // Also verify reverse direction: storing a deeper winning mate in TT
        // at ply 1/2 keeps stored TT scores within [-mateUpper, mateUpper]
        // and gives consistent results when probed from a shallower ply.
        final reverseTT = TranspositionTable();
        const mateIn2Fen = '2r3k1/5ppp/8/1Q6/8/8/8/4R1K1 w - - 0 1';
        final mateIn2Game = Game(fen: mateIn2Fen);
        final mateIn2Res = await Engine(
          game: mateIn2Game,
          tt: reverseTT,
        ).search(maxDepth: 4);
        expect(mateIn2Res.eval, equals(Bishop.mateUpper - 3));

        // Inspect TT entry after e1e8 (stored at ply 1: node-relative -mateUpper + 2)
        mateIn2Game.makeMoveString('e1e8');
        final afterE1E8Hash = mateIn2Game.state.hash;
        final afterE1E8Entry = reverseTT.get(afterE1E8Hash);
        expect(afterE1E8Entry, isNotNull);
        expect(afterE1E8Entry!.value, equals(-Bishop.mateUpper + 2));
        expect(
          afterE1E8Entry.value.abs(),
          lessThanOrEqualTo(Bishop.mateUpper),
        );

        // Now probe afterE1E8 directly as root (ply 0 -> score -mateUpper + 2)
        final afterE1E8Res = await Engine(
          game: mateIn2Game,
          tt: reverseTT,
        ).search(maxDepth: 3);
        expect(afterE1E8Res.eval, equals(-Bishop.mateUpper + 2));
      },
    );
  });
}

int _whitePawnSquareBonus(
  Game game,
  Colour player,
  SquareIndex targetSq,
  int bonus,
) {
  final sq = game.board[targetSq];
  final pawnType = game.variant.pieces.indexWhere((p) => p.symbol == 'P');
  final hasWhitePawn =
      sq.isNotEmpty && sq.colour == Bishop.white && sq.kind.value == pawnType;
  final whiteBonus = hasWhitePawn ? bonus : 0;
  return player == Bishop.white ? whiteBonus : -whiteBonus;
}

class _PreferSquareEngine extends Engine {
  final SquareIndex preferredSquare;
  final int bonus;

  _PreferSquareEngine({
    required super.game,
    required this.preferredSquare,
    required this.bonus,
  });

  @override
  int evaluate(Colour player) =>
      evaluateMaterial(player) +
      _whitePawnSquareBonus(game, player, preferredSquare, bonus);
}
