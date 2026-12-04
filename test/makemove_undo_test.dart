import 'package:bishop/bishop.dart';
import 'package:test/test.dart';

void main() {
  group('makeMove / undo transactional symmetry', () {
    test(
      'external makeMove returning false on forbidChecks (Racing Kings) leaves history and zobrist.hashes unchanged',
      () {
        for (final generateMeta in [true, false]) {
          final g = Game(
            variant: CommonVariants.racingKings(),
            fen: '8/1k6/4N3/7K/8/8/8/8 w - - 0 1',
          );
          final initialHistoryLen = g.history.length;
          final initialFen = g.fen;
          final initialState = g.state;
          final initialHashes = Map<int, int>.from(g.zobrist.hashes);

          // e6d8 gives check to the black king on b7, forbidden in Racing Kings.
          final checkMove = StandardMove(
            from: g.size.squareNumber('e6'),
            to: g.size.squareNumber('d8'),
          );

          expect(g.makeMove(checkMove, generateMeta), isFalse);
          expect(g.history.length, initialHistoryLen);
          expect(g.state, initialState);
          expect(g.fen, initialFen);
          expect(g.zobrist.hashes, initialHashes);
        }
      },
    );

    test(
      'external makeMove returning false on afterMove InvalidMoveResult (Xiangqi flying generals) leaves history and zobrist.hashes unchanged',
      () {
        for (final generateMeta in [true, false]) {
          // Moving the red rook from e5 off the e-file exposes the generals on e1 and e10.
          final g = Game(
            variant: Xiangqi.variant(),
            fen: '4k4/9/9/9/9/4R4/9/9/9/4K4 w - - 0 1',
          );
          final initialHistoryLen = g.history.length;
          final initialFen = g.fen;
          final initialState = g.state;
          final initialHashes = Map<int, int>.from(g.zobrist.hashes);

          final illegalMove = StandardMove(
            from: g.size.squareNumber('e5'),
            to: g.size.squareNumber('d5'),
          );

          expect(g.makeMove(illegalMove, generateMeta), isFalse);
          expect(g.history.length, initialHistoryLen);
          expect(g.state, initialState);
          expect(g.fen, initialFen);
          expect(g.zobrist.hashes, initialHashes);
        }
      },
    );

    test(
      'toSan on a move rejected by forbidChecks or afterMove leaves history and zobrist.hashes unchanged',
      () {
        final rk = Game(
          variant: CommonVariants.racingKings(),
          fen: '8/1k6/4N3/7K/8/8/8/8 w - - 0 1',
        );
        final rkHashes = Map<int, int>.from(rk.zobrist.hashes);
        final rkCheckMove = StandardMove(
          from: rk.size.squareNumber('e6'),
          to: rk.size.squareNumber('d8'),
        );
        expect(rk.toSan(rkCheckMove), 'invalid');
        expect(rk.history.length, 1);
        expect(rk.zobrist.hashes, rkHashes);

        final xq = Game(
          variant: Xiangqi.variant(),
          fen: '4k4/9/9/9/9/4R4/9/9/9/4K4 w - - 0 1',
        );
        final xqHashes = Map<int, int>.from(xq.zobrist.hashes);
        final xqIllegal = StandardMove(
          from: xq.size.squareNumber('e5'),
          to: xq.size.squareNumber('d5'),
        );
        expect(xq.toSan(xqIllegal), 'invalid');
        expect(xq.history.length, 1);
        expect(xq.zobrist.hashes, xqHashes);
      },
    );

    test(
      'generateLegalMoves with forbidChecks (Racing Kings) leaves history and zobrist.hashes intact',
      () {
        final g = Game(
          variant: CommonVariants.racingKings(),
          fen: '8/1k6/4N3/7K/8/8/8/8 w - - 0 1',
        );
        expect(g.makeMoveString('e6d4'), isTrue);
        final historySnapshot = List<BishopState>.from(g.history);
        final hashesSnapshot = Map<int, int>.from(g.zobrist.hashes);

        final blackMoves = g.generateLegalMoves();
        expect(blackMoves, isNotEmpty);
        expect(g.history, historySnapshot);
        expect(g.zobrist.hashes, hashesSnapshot);

        // Also test when a move would repeat a previous state hash in zobrist.hashes
        // while giving check (ensuring undo() doesn't decrement un-incremented hashes).
        final g2 = Game(
          variant: CommonVariants.racingKings(),
          fen: '8/1k6/4N3/7K/8/8/8/8 w - - 0 1',
        );
        expect(g2.makeMoveString('h5g5'), isTrue);
        expect(g2.makeMoveString('b7a7'), isTrue);
        final g2History = List<BishopState>.from(g2.history);
        final g2Hashes = Map<int, int>.from(g2.zobrist.hashes);
        g2.generateLegalMoves();
        expect(g2.history, g2History);
        expect(g2.zobrist.hashes, g2Hashes);
      },
    );

    test(
      'generateLegalMoves with afterMove InvalidMoveResult (Xiangqi flying generals) leaves history and zobrist.hashes intact',
      () {
        final g = Game(
          variant: Xiangqi.variant(),
          fen: '3k5/9/9/9/9/3N5/9/9/9/4K4 w - - 0 1',
        );
        expect(g.makeMoveString('d5e7'), isTrue);
        expect(g.makeMoveString('d10e10'), isTrue);

        final historySnapshot = List<BishopState>.from(g.history);
        final hashesSnapshot = Map<int, int>.from(g.zobrist.hashes);

        final moves = g.generateLegalMoves();
        // Moving the knight off e7 is illegal due to flying generals.
        expect(
          moves.any((m) => g.toAlgebraic(m) == 'e7c6'),
          isFalse,
        );
        expect(g.history, historySnapshot);
        expect(g.zobrist.hashes, hashesSnapshot);
      },
    );

    test(
      'generateLegalMoves with beforeMove InvalidMoveResult leaves history and zobrist.hashes intact',
      () {
        // Reject moves targeting rank 3 via ActionEvent.beforeMove.
        final variant = Variant.standard().withAction(
          Action(
            event: ActionEvent.beforeMove,
            precondition: (t) =>
                t.variant.boardSize.rank(t.move.to) == Bishop.rank3,
            action: ActionDefinitions.invalidateMove,
          ),
        );
        final g = Game(variant: variant);
        // Make prior moves so history.length > 1 (e2e4 and e7e5 do not target rank 3).
        expect(g.makeMoveString('e2e4'), isTrue);
        expect(g.makeMoveString('e7e5'), isTrue);
        expect(g.history.length, 3);

        final historyBeforeGen = List<BishopState>.from(g.history);
        final hashesBeforeGen = Map<int, int>.from(g.zobrist.hashes);
        final fenBeforeGen = g.fen;

        final moves = g.generateLegalMoves();
        expect(moves.any((m) => g.toAlgebraic(m) == 'g1f3'), isFalse);
        expect(g.history, historyBeforeGen);
        expect(g.zobrist.hashes, hashesBeforeGen);
        expect(g.fen, fenBeforeGen);

        // Also test external makeMove on a beforeMove-rejected move.
        final nf3 = StandardMove(
          from: g.size.squareNumber('g1'),
          to: g.size.squareNumber('f3'),
        );
        expect(g.makeMove(nf3), isFalse);
        expect(g.history, historyBeforeGen);
        expect(g.zobrist.hashes, hashesBeforeGen);
      },
    );

    test(
      'generateDrops and generatePass with beforeMove/afterMove rejections and forbidChecks leave history and zobrist.hashes intact',
      () {
        // Variant with hands, pass, forbidChecks, and beforeMove/afterMove rejections.
        final variant = Variant.crazyhouse().copyWith(
          forbidChecks: true,
          passOptions: PassOptions.standard,
          actions: [
            Action(
              event: ActionEvent.beforeMove,
              precondition: (t) =>
                  t.move is DropMove &&
                  t.move.to == t.variant.boardSize.squareNumber('e4'),
              action: ActionDefinitions.invalidateMove,
            ),
            Action(
              event: ActionEvent.afterMove,
              precondition: (t) =>
                  (t.move is DropMove &&
                      t.move.to == t.variant.boardSize.squareNumber('d4')) ||
                  t.move is PassMove,
              action: ActionDefinitions.invalidateMove,
            ),
          ],
        );

        final g = Game(
          variant: variant,
          fen: '4k3/8/8/8/8/8/8/4K3[Pp] w - - 0 1',
        );
        // Make one valid move so history.length > 1 (where unguarded undo() would pop a real state).
        expect(g.makeMoveString('e1d1'), isTrue);
        expect(g.history.length, 2);

        final historySnapshot = List<BishopState>.from(g.history);
        final hashesSnapshot = Map<int, int>.from(g.zobrist.hashes);

        final blackMoves = g.generateLegalMoves();
        // Drop on e4 is rejected by beforeMove; drop on d4 is rejected by afterMove;
        // drop giving check is rejected by forbidChecks; PassMove is rejected by afterMove.
        expect(blackMoves.any((m) => m is PassMove), isFalse);
        expect(
          blackMoves.any(
            (m) =>
                m is DropMove &&
                (m.to == g.size.squareNumber('e4') ||
                    m.to == g.size.squareNumber('d4')),
          ),
          isFalse,
        );
        expect(g.history, historySnapshot);
        expect(g.zobrist.hashes, hashesSnapshot);

        // Verify generateDrops and generatePass directly as well.
        final drops = g.generateDrops(Bishop.black);
        expect(
          drops.any(
            (m) =>
                m.to == g.size.squareNumber('e4') ||
                m.to == g.size.squareNumber('d4'),
          ),
          isFalse,
        );
        expect(g.history, historySnapshot);
        expect(g.zobrist.hashes, hashesSnapshot);

        expect(g.generatePass(Bishop.black), isNull);
        expect(g.history, historySnapshot);
        expect(g.zobrist.hashes, hashesSnapshot);

        // Also test generatePass rejected by beforeMove.
        final beforeMovePassVariant = Variant.standard().copyWith(
          passOptions: PassOptions.standard,
          actions: [
            Action(
              event: ActionEvent.beforeMove,
              precondition: (t) => t.move is PassMove,
              action: ActionDefinitions.invalidateMove,
            ),
          ],
        );
        final gPass = Game(variant: beforeMovePassVariant);
        expect(gPass.makeMoveString('e2e4'), isTrue);
        final passHistory = List<BishopState>.from(gPass.history);
        final passHashes = Map<int, int>.from(gPass.zobrist.hashes);
        expect(gPass.generatePass(Bishop.black), isNull);
        expect(gPass.history, passHistory);
        expect(gPass.zobrist.hashes, passHashes);
      },
    );
  });
}
