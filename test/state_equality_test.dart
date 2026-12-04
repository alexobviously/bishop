import 'package:bishop/bishop.dart';
import 'package:test/test.dart';

void main() {
  group('BishopState equality', () {
    test('identical initial states from separate Game instances are equal', () {
      final g1 = Game(variant: Variant.standard());
      final g2 = Game(variant: Variant.standard());

      expect(g1.state, equals(g2.state));
      expect(g1.state.hashCode, equals(g2.state.hashCode));

      final seen = <BishopState>{g1.state};
      expect(seen.contains(g2.state), isTrue);
    });

    test(
      'identical states after moves from separate Game instances are equal',
      () {
        final g1 = Game(variant: Variant.standard());
        final g2 = Game(variant: Variant.standard());
        const moves = ['e2e4', 'c7c5', 'g1f3', 'd7d6', 'd2d4', 'c5d4'];

        for (final m in moves) {
          expect(g1.makeMoveString(m), isTrue);
          expect(g2.makeMoveString(m), isTrue);
        }

        expect(g1.state, equals(g2.state));
        expect(g1.state.hashCode, equals(g2.state.hashCode));
      },
    );

    test('states differing only in meta are equal with equal hashCode', () {
      final g1 = Game(variant: Variant.standard());
      final g2 = Game(variant: Variant.standard());

      final m1 = g1.getMove('e2e4')!;
      final m2 = g2.getMove('e2e4')!;

      expect(g1.makeMove(m1, true), isTrue);
      expect(g2.makeMove(m2, false), isTrue);

      expect(g1.state.meta, isNotNull);
      expect(g2.state.meta, isNull);
      expect(g1.state, equals(g2.state));
      expect(g2.state, equals(g1.state));
      expect(g1.state.hashCode, equals(g2.state.hashCode));

      final withDifferentMeta = g2.state.copyWith(
        meta: StateMeta(
          variant: g2.variant,
          moveMeta: const MoveMeta(algebraic: 'other', formatted: 'other'),
        ),
      );
      expect(withDifferentMeta, equals(g1.state));
      expect(withDifferentMeta.hashCode, equals(g1.state.hashCode));
    });

    test(
      'states with hands, gates, virginFiles, and checks compare by value',
      () {
        final crazy1 = Game(variant: Variant.crazyhouse());
        final crazy2 = Game(variant: Variant.crazyhouse());
        for (final m in ['e2e4', 'd7d5', 'e4d5']) {
          expect(crazy1.makeMoveString(m), isTrue);
          expect(crazy2.makeMoveString(m), isTrue);
        }
        expect(crazy1.state, equals(crazy2.state));
        expect(crazy1.state.hashCode, equals(crazy2.state.hashCode));

        final three1 = Game(variant: Variant.threeCheck());
        final three2 = Game(variant: Variant.threeCheck());
        for (final m in ['e2e4', 'e7e5', 'd1h5', 'g7g6', 'h5e5']) {
          expect(three1.makeMoveString(m), isTrue);
          expect(three2.makeMoveString(m), isTrue);
        }
        expect(three1.state.checks, isNot(equals([0, 0])));
        expect(three1.state, equals(three2.state));
        expect(three1.state.hashCode, equals(three2.state.hashCode));

        final seirawan1 = Game(variant: CommonVariants.seirawan());
        final seirawan2 = Game(variant: CommonVariants.seirawan());
        expect(seirawan1.makeMoveString('b1c3'), isTrue);
        expect(seirawan2.makeMoveString('b1c3'), isTrue);
        expect(seirawan1.state, equals(seirawan2.state));
        expect(seirawan1.state.hashCode, equals(seirawan2.state.hashCode));
      },
    );

    test('states differing in any semantic field are not equal', () {
      final base = Game(variant: Variant.standard()).state;

      final modifiedBoard = base.board.copy();
      modifiedBoard[const SquareIndex(0)] = SquareContent.empty;
      expect(base.copyWith(board: modifiedBoard), isNot(equals(base)));

      expect(
        base.copyWith(
          move: const StandardMove(
            from: SquareIndex(12),
            to: SquareIndex(28),
            setEnPassant: true,
          ),
        ),
        isNot(equals(base)),
      );

      expect(base.copyWith(turn: Bishop.black), isNot(equals(base)));
      expect(base.copyWith(halfMoves: base.halfMoves + 1), isNot(equals(base)));
      expect(base.copyWith(fullMoves: base.fullMoves + 1), isNot(equals(base)));
      expect(
        base.copyWith(castlingRights: CastlingRights.none),
        isNot(equals(base)),
      );
      expect(
        base.copyWith(epSquare: const SquareIndex(20)),
        isNot(equals(base)),
      );
      expect(
        base.copyWith(epSquare: const SquareIndex(20)),
        isNot(equals(base.copyWith(epSquare: const SquareIndex(21)))),
      );

      expect(
        base.copyWith(
          royalSquares: [base.royalSquares[0] + 1, base.royalSquares[1]],
        ),
        isNot(equals(base)),
      );
      expect(
        base.copyWith(
          castlingSquares: [
            base.castlingSquares[0] + 1,
            base.castlingSquares[1],
          ],
        ),
        isNot(equals(base)),
      );

      expect(
        base.copyWith(
          virginFiles: [
            [0, 1],
            [0, 1],
          ],
        ),
        isNot(equals(base)),
      );
      expect(
        base.copyWith(
          virginFiles: [
            [0, 1],
            [0, 2],
          ],
        ),
        isNot(
          equals(
            base.copyWith(
              virginFiles: [
                [0, 1],
                [0, 1],
              ],
            ),
          ),
        ),
      );

      expect(
        base.copyWith(
          hands: [
            [const PieceKind(1)],
            [],
          ],
        ),
        isNot(equals(base)),
      );
      expect(
        base.copyWith(
          hands: [
            [const PieceKind(1)],
            [],
          ],
        ),
        isNot(
          equals(
            base.copyWith(
              hands: [
                [const PieceKind(2)],
                [],
              ],
            ),
          ),
        ),
      );

      expect(
        base.copyWith(
          gates: [
            [const PieceKind(1)],
            [],
          ],
        ),
        isNot(equals(base)),
      );
      expect(
        base.copyWith(
          gates: [
            [const PieceKind(1)],
            [],
          ],
        ),
        isNot(
          equals(
            base.copyWith(
              gates: [
                [const PieceKind(2)],
                [],
              ],
            ),
          ),
        ),
      );

      final modifiedPieces = List<int>.from(base.pieces);
      modifiedPieces[0] += 1;
      expect(base.copyWith(pieces: modifiedPieces), isNot(equals(base)));

      expect(base.copyWith(checks: [1, 0]), isNot(equals(base)));
      expect(
        base.copyWith(result: const WonGameCheckmate(winner: Bishop.white)),
        isNot(equals(base)),
      );
      expect(base.copyWith(hash: base.hash ^ 1), isNot(equals(base)));
    });
  });

  group('GameResult equality', () {
    test(
      'equal non-const GameResult instances are equal with equal hashCode',
      () {
        // Build dynamic runtime values to avoid Dart canonicalising const objects.
        final white = Colour(int.parse('0'));
        final black = Colour(int.parse('1'));
        final count3 = int.parse('3');
        final sq12 = SquareIndex(int.parse('12'));
        final pts10 = int.parse('10');
        final half100 = int.parse('100');
        final pieceP = String.fromCharCodes([80]);

        final pairs = <(GameResult, GameResult)>[
          // Intentional non-const calls to verify value equality without canonicalisation.
          // ignore: prefer_const_constructors
          (InvalidMoveResult(), InvalidMoveResult()),
          (WonGame(winner: white), WonGame(winner: white)),
          // ignore: prefer_const_constructors
          (DrawnGame(), DrawnGame()),
          (WonGameCheckmate(winner: white), WonGameCheckmate(winner: white)),
          (
            WonGameCheckLimit(winner: white, numChecks: count3),
            WonGameCheckLimit(winner: white, numChecks: count3),
          ),
          (
            WonGameEnteredRegion(winner: white, square: sq12),
            WonGameEnteredRegion(winner: white, square: sq12),
          ),
          (
            WonGameExitedRegion(winner: black, square: sq12),
            WonGameExitedRegion(winner: black, square: sq12),
          ),
          (WonGameRoyalDead(winner: white), WonGameRoyalDead(winner: white)),
          (
            WonGameElimination(winner: white, pieceType: pieceP),
            WonGameElimination(winner: white, pieceType: pieceP),
          ),
          (WonGameStalemate(winner: black), WonGameStalemate(winner: black)),
          (
            WonGamePoints(winner: white, points: pts10),
            WonGamePoints(winner: white, points: pts10),
          ),
          // ignore: prefer_const_constructors
          (DrawnGameStalemate(), DrawnGameStalemate()),
          // ignore: prefer_const_constructors
          (DrawnGameInsufficientMaterial(), DrawnGameInsufficientMaterial()),
          (
            DrawnGameRepetition(repeats: count3),
            DrawnGameRepetition(repeats: count3),
          ),
          (
            DrawnGameLength(halfMoves: half100),
            DrawnGameLength(halfMoves: half100),
          ),
          // ignore: prefer_const_constructors
          (DrawnGameBothRoyalsDead(), DrawnGameBothRoyalsDead()),
          // ignore: prefer_const_constructors
          (DrawnGameElimination(), DrawnGameElimination()),
          (DrawnGamePoints(pts10), DrawnGamePoints(pts10)),
          (
            DrawnGameEnteredRegion(player: white, square: sq12),
            DrawnGameEnteredRegion(player: white, square: sq12),
          ),
          (
            DrawnGameExitedRegion(player: black, square: sq12),
            DrawnGameExitedRegion(player: black, square: sq12),
          ),
        ];

        for (final (a, b) in pairs) {
          expect(identical(a, b), isFalse);
          expect(a, equals(b));
          expect(a.hashCode, equals(b.hashCode));
        }
      },
    );

    test('GameResult instances differing in type or fields are not equal', () {
      expect(
        const WonGame(winner: Bishop.white),
        isNot(equals(const WonGame(winner: Bishop.black))),
      );
      expect(
        const WonGameCheckmate(winner: Bishop.white),
        isNot(equals(const WonGame(winner: Bishop.white))),
      );
      expect(
        const WonGameCheckLimit(winner: Bishop.white, numChecks: 3),
        isNot(
          equals(const WonGameCheckLimit(winner: Bishop.white, numChecks: 2)),
        ),
      );
      expect(
        const WonGameEnteredRegion(
          winner: Bishop.white,
          square: SquareIndex(10),
        ),
        isNot(
          equals(
            const WonGameExitedRegion(
              winner: Bishop.white,
              square: SquareIndex(10),
            ),
          ),
        ),
      );
      expect(
        const WonGameEnteredRegion(
          winner: Bishop.white,
          square: SquareIndex(10),
        ),
        isNot(
          equals(
            const WonGameEnteredRegion(
              winner: Bishop.white,
              square: SquareIndex(11),
            ),
          ),
        ),
      );
      expect(
        const WonGameElimination(winner: Bishop.white, pieceType: 'P'),
        isNot(
          equals(
            const WonGameElimination(winner: Bishop.white, pieceType: 'N'),
          ),
        ),
      );
      expect(
        const WonGamePoints(winner: Bishop.white, points: 5),
        isNot(equals(const WonGamePoints(winner: Bishop.white, points: 6))),
      );
      expect(
        const DrawnGameStalemate(),
        isNot(equals(const DrawnGame())),
      );
      expect(
        const DrawnGameRepetition(repeats: 3),
        isNot(equals(const DrawnGameRepetition(repeats: 5))),
      );
      expect(
        const DrawnGameLength(halfMoves: 100),
        isNot(equals(const DrawnGameLength(halfMoves: 150))),
      );
      expect(
        const DrawnGamePoints(10),
        isNot(equals(const DrawnGamePoints(20))),
      );
      expect(
        const DrawnGameEnteredRegion(
          player: Bishop.white,
          square: SquareIndex(10),
        ),
        isNot(
          equals(
            const DrawnGameEnteredRegion(
              player: Bishop.black,
              square: SquareIndex(10),
            ),
          ),
        ),
      );
      expect(
        const DrawnGameExitedRegion(
          player: Bishop.white,
          square: SquareIndex(10),
        ),
        isNot(
          equals(
            const DrawnGameExitedRegion(
              player: Bishop.white,
              square: SquareIndex(11),
            ),
          ),
        ),
      );
    });
  });

  group('MaskedState equality', () {
    test('equal MaskedState instances are equal with equal hashCode', () {
      final g1 = Game(variant: Variant.standard());
      final g2 = Game(variant: Variant.standard());
      final mask1 = List<int>.filled(g1.state.board.length, 1);
      final mask2 = List<int>.filled(g2.state.board.length, 1);

      final m1 = MaskedState.mask(mask: mask1, state: g1.state);
      final m2 = MaskedState.mask(mask: mask2, state: g2.state);

      expect(m1, equals(m2));
      expect(m1.hashCode, equals(m2.hashCode));
    });

    test('BishopState and MaskedState are never equal', () {
      final base = Game(variant: Variant.standard()).state;
      final mask = List<int>.filled(base.board.length, 1);
      final masked = MaskedState.mask(mask: mask, state: base);

      expect(base == masked, isFalse);
      expect(masked == base, isFalse);
    });

    test('MaskedState instances differing in mask or flags are not equal', () {
      final base = Game(variant: Variant.standard()).state;
      final maskA = List<int>.filled(base.board.length, 1);
      final maskB = List<int>.filled(base.board.length, 1)..[0] = 0;

      final mA = MaskedState.mask(mask: maskA, state: base);
      final mB = MaskedState.mask(mask: maskB, state: base);
      expect(mA, isNot(equals(mB)));

      final mHands = MaskedState(
        mask: maskA,
        maskedHands: true,
        board: mA.board,
        turn: mA.turn,
        halfMoves: mA.halfMoves,
        fullMoves: mA.fullMoves,
        castlingRights: mA.castlingRights,
        royalSquares: mA.royalSquares,
        castlingSquares: mA.castlingSquares,
        virginFiles: mA.virginFiles,
        pieces: mA.pieces,
        hash: mA.hash,
      );
      expect(mA, isNot(equals(mHands)));

      final mGates = MaskedState(
        mask: maskA,
        maskedGates: true,
        board: mA.board,
        turn: mA.turn,
        halfMoves: mA.halfMoves,
        fullMoves: mA.fullMoves,
        castlingRights: mA.castlingRights,
        royalSquares: mA.royalSquares,
        castlingSquares: mA.castlingSquares,
        virginFiles: mA.virginFiles,
        pieces: mA.pieces,
        hash: mA.hash,
      );
      expect(mA, isNot(equals(mGates)));
    });

    test('MaskedState instances differing only in meta are equal', () {
      final g1 = Game(variant: Variant.standard());
      final g2 = Game(variant: Variant.standard());
      g1.makeMove(g1.getMove('e2e4')!, true);
      g2.makeMove(g2.getMove('e2e4')!, false);

      final mask1 = List<int>.filled(g1.state.board.length, 1);
      final mask2 = List<int>.filled(g2.state.board.length, 1);
      final m1 = MaskedState.mask(mask: mask1, state: g1.state);
      final m2 = MaskedState.mask(mask: mask2, state: g2.state);

      expect(m1, equals(m2));
      expect(m1.hashCode, equals(m2.hashCode));
    });
  });
}
