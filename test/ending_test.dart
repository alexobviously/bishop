import 'package:bishop/bishop.dart';
import 'package:test/test.dart';

void main() {
  group('Endings', () {
    test('WonGameCheckmate', () {
      final g = Game(fen: 'k7/2K5/8/8/8/8/8/1R6 w - - 0 1');
      g.makeMoveString('b1a1');
      expect(g.result, isA<WonGameCheckmate>());
      expect(g.winner, Bishop.white);
    });
    test('DrawnGameStalemate', () {
      final g = Game(fen: 'k7/8/8/1Q6/8/4K3/8/8 w - - 0 1');
      g.makeMoveString('b5b6');
      expect(g.result, isA<DrawnGameStalemate>());
    });
    test('WonGameStalemate', () {
      final g = Game(
        variant: Variant.standard().copyWith(
          gameEndConditions: GameEndConditionSet.symmetric(
            const GameEndConditions(stalemate: EndType.lose),
          ),
        ),
        fen: 'k7/8/8/1Q6/8/4K3/8/8 w - - 0 1',
      );
      g.makeMoveString('b5b6');
      expect(g.result, isA<WonGameStalemate>());
      expect(g.winner, Bishop.white);
    });
    test('WonGameEnteredRegion (koth)', () {
      final g = Game(
        variant: Variant.kingOfTheHill(),
        fen: '8/8/3k4/8/8/4K3/8/8 b - - 0 1',
      );
      g.makeMoveString('d6d5');
      expect(g.result, isA<WonGameEnteredRegion>());
      expect(g.winner, Bishop.black);
    });
    test('WonGameCheckLimit (3c)', () {
      final g = Game(variant: Variant.threeCheck());
      g.makeMultipleMoves([
        'e2e4', 'd7d5', 'd1f3', 'd5e4', 'f3f7',
        'e8d7', 'f7f5', 'd7e8', 'f5b5', //
      ]);
      expect(g.result, isA<WonGameCheckLimit>());
      expect(g.winner, Bishop.white);
    });
    test('WonGameRoyalDead (atomic)', () {
      final g = Game(
        variant: Variant.atomic(),
        fen: 'rnbqkb1r/pppppppp/8/4N3/4P1n1/8/PPPP1PPP/RNBQKB1R b KQkq - 2 3',
      );
      g.makeMoveString('g4f2');
      expect(g.result, isA<WonGameRoyalDead>());
      expect(g.winner, Bishop.black);
    });
    test('DrawnGameInsufficientMaterial', () {
      final g = Game(fen: '8/2N5/8/8/3Kr3/8/8/7k w - - 0 1');
      g.makeMoveString('d4e4');
      expect(g.result, isA<DrawnGameInsufficientMaterial>());
    });
    test('DrawnGameRepetition', () {
      final g = Game(fen: '1R6/8/8/8/3K2r1/8/8/7k w - - 0 1');
      g.makeMultipleMoves(
        ['d4d5', 'g4g5', 'd5d4', 'g5g4', 'd4d5', 'g4g5', 'd5d4', 'g5g4'],
      );
      expect(g.result, isA<DrawnGameRepetition>());
    });
    test('DrawnGameLength', () {
      final g = Game(fen: '8/8/4p3/3pBbK1/3P1P2/3k4/8/8 b - - 99 105');
      g.makeMoveString('d3e3');
      expect(g.result, isA<DrawnGameLength>());
    });
    test('DrawnGameBothRoyalsDead', () {
      final g = Game(
        variant: Variant.atomic(allowExplosionDraw: true),
        fen: '8/8/5k2/3KR3/8/8/8/4r3 b - - 0 1',
      );
      g.makeMoveString('e1e5');
      expect(g.result, isA<DrawnGameBothRoyalsDead>());
    });
    test('WonGameElimination', () {
      final g = Game(
        variant: Variant.horde(),
        fen: '1k6/8/8/1P5r/8/8/8/8 b - - 0 1',
      );
      g.makeMoveString('h5b5');
      expect(g.result, isA<WonGameElimination>());
      expect(g.winner, Bishop.black);
    });
    test('WonGameElimination (Antichess)', () {
      final g = Game(
        variant: CommonVariants.antichess(),
        fen: '8/3r4/8/8/8/8/3R4/8 w - - 0 1',
      );
      g.makeMoveString('d2d7');
      expect(g.result, isA<WonGameElimination>());
      expect(g.winner, Bishop.black);
    });
  });
  test('Soft result - no draw on points in domination', () {
    final g = Game(variant: MiscVariants.domination(scoreLimit: 15));
    String moves =
        'c3 Nc6 Nh3 g6 e4 Ne5 Nf4 e6 h3 c6 g4 Nc4 Qc2 Ba3 Ne2 Ne3 d4';
    g.makeMultipleMoves(moves.split(' '), san: true);
    // white score
    expect(g.getCustomState(0), 14);
    // before soft moves, this was a `DrawnGameStalemate`
    expect(g.result, null);
    g.makeRandomMove();
    expect(g.result, isA<WonGamePoints>());
    expect(g.winner, Bishop.white);
  });
  group('Colour & Ending Helpers', () {
    test('GameEndings.winner returns Colour? and WonGame uses Colour', () {
      final ongoing = Game();
      final Colour? ongoingWinner = ongoing.winner;
      expect(ongoingWinner, isNull);

      final draw = Game(fen: 'k7/8/8/1Q6/8/4K3/8/8 w - - 0 1');
      draw.makeMoveString('b5b6');
      final Colour? drawWinner = draw.winner;
      expect(drawWinner, isNull);

      final win = Game(fen: 'k7/2K5/8/8/8/8/8/1R6 w - - 0 1');
      win.makeMoveString('b1a1');
      final Colour? whiteWinner = win.winner;
      expect(whiteWinner, Colour.white);
      expect(whiteWinner, isNot(Colour.black));

      const res = WonGameCheckmate(winner: .black);
      final Colour blackWinner = res.winner;
      expect(blackWinner, Colour.black);
      expect(res.scoreString, '0-1');
    });

    test(
      'GameEndings.wonBy and lostBy accept Colour and respect soft results',
      () {
        final ongoing = Game();
        expect(ongoing.wonBy(.white), isFalse);
        expect(ongoing.wonBy(.black), isFalse);
        expect(ongoing.lostBy(.white), isFalse);
        expect(ongoing.lostBy(.black), isFalse);

        final koth = Game(
          variant: Variant.kingOfTheHill(),
          fen: '8/8/3k4/8/8/4K3/8/8 b - - 0 1',
        );
        koth.makeMoveString('d6d5');
        expect(koth.wonBy(.black), isTrue);
        expect(koth.wonBy(.white), isFalse);
        expect(koth.lostBy(.white), isTrue);
        expect(koth.lostBy(.black), isFalse);
        expect(koth.wonBy(.black, ignoreSoftResults: true), isTrue);
        expect(koth.lostBy(.white, ignoreSoftResults: true), isTrue);

        final domination = Game(
          variant: MiscVariants.domination(scoreLimit: 15),
        );
        const moves =
            'c3 Nc6 Nh3 g6 e4 Ne5 Nf4 e6 h3 c6 g4 Nc4 Qc2 Ba3 Ne2 Ne3 d4';
        domination.makeMultipleMoves(moves.split(' '), san: true);
        domination.makeRandomMove();
        expect(domination.wonBy(.white), isTrue);
        expect(domination.wonBy(.black), isFalse);
        expect(domination.lostBy(.black), isTrue);
        expect(domination.lostBy(.white), isFalse);
        expect(domination.wonBy(.white, ignoreSoftResults: true), isFalse);
        expect(domination.lostBy(.black, ignoreSoftResults: true), isFalse);

        final draw = Game(
          variant: Variant.atomic(allowExplosionDraw: true),
          fen: '8/8/5k2/3KR3/8/8/8/4r3 b - - 0 1',
        );
        draw.makeMoveString('e1e5');
        expect(draw.winner, isNull);
        expect(draw.wonBy(.white), isFalse);
        expect(draw.wonBy(.black), isFalse);
        expect(draw.lostBy(.white), isFalse);
        expect(draw.lostBy(.black), isFalse);
      },
    );

    test('DrawnGameEnteredRegion and DrawnGameExitedRegion use Colour', () {
      const entered = DrawnGameEnteredRegion(
        player: .white,
        square: SquareIndex(0),
      );
      final Colour enteredPlayer = entered.player;
      expect(enteredPlayer, Colour.white);
      expect(entered.readable, 'Drawn by White entering region');

      const exited = DrawnGameExitedRegion(
        player: .black,
        square: SquareIndex(7),
      );
      final Colour exitedPlayer = exited.player;
      expect(exitedPlayer, Colour.black);
      expect(exited.readable, 'Drawn by Black exiting region');

      final exitDrawVariant = Variant.standard().copyWith(
        actions: [
          ActionExitRegionEnding(
            region: const RectRegion(
              startRank: Bishop.rank1,
              endRank: Bishop.rank1,
            ),
            endType: EndType.draw,
          ),
        ],
      );
      final g = Game(
        variant: exitDrawVariant,
        fen: '4k3/8/8/8/8/8/8/R3K3 w - - 0 1',
      );
      g.makeMoveString('a1a2');
      expect(g.result, isA<DrawnGameExitedRegion>());
      final exitedResult = g.result as DrawnGameExitedRegion;
      final Colour player = exitedResult.player;
      expect(player, Colour.white);
      expect(g.drawn, isTrue);
      expect(g.winner, isNull);
    });

    test('GameEndConditionSet.operator [] accepts Colour', () {
      const whiteCond = GameEndConditions(stalemate: EndType.lose);
      const blackCond = GameEndConditions(checkLimit: 3);
      const set = GameEndConditionSet(whiteCond, blackCond);

      expect(set[.white], whiteCond);
      expect(set[.black], blackCond);
      expect(() => set[.neutralHostile], throwsRangeError);
    });
  });
}
