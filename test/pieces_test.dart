import 'package:bishop/bishop.dart';
import 'package:test/test.dart';

void main() {
  List<CountMovesTest> countMoveTests = [
    const CountMovesTest('N', 8),
    const CountMovesTest('Q', 8),
    const CountMovesTest('B', 4),
    const CountMovesTest('fmWfceFifmnD', 4), // pawn
    const CountMovesTest('BN', 12),
    const CountMovesTest('FWDA', 16), // musketeer elephant
    const CountMovesTest('B2ND', 16), // musketeer spider
    const CountMovesTest('B10ND', 16),
    const CountMovesTest('FWDsN', 16), // musketeer cannon
    const CountMovesTest('rbB', 1),
    const CountMovesTest('fR', 1),
    const CountMovesTest('bB', 2),
    const CountMovesTest('fsN', 2),
    const CountMovesTest('vZ', 4),
    const CountMovesTest('lfC', 1),
    const CountMovesTest('flrbN', 2), // works but should it?
  ];
  List<MoveTest> moveTests = [
    const MoveTest('ffN', ['c6', 'e6']),
    const MoveTest('lfN', ['c6']),
    const MoveTest('lhN', ['c6', 'b5', 'b3', 'c2']),
    const MoveTest('rfZ', ['f7']),
    const MoveTest('bhC', ['c1', 'e1', 'g3', 'a3']),
    const MoveTest('rbF1', ['e3']),
    const MoveTest('vN', ['c2', 'c6', 'e2', 'e6']),
    const MoveTest('fslbC', ['a5', 'g5', 'c1']),
    const MoveTest('(4,1)', ['c8', 'e8', 'h3', 'h5']),
    const MoveTest('r(4,3)', ['h1', 'h7']),
    const MoveTest('frN2rfN', ['f5', 'h6', 'e6']),
    const MoveTest(
      'N0',
      ['b8', 'f8', 'c6', 'e6', 'h6', 'b5', 'f5', 'b3', 'f3', 'c2', 'e2', 'h2'],
    ),
  ];
  group('Pieces', () {
    for (CountMovesTest t in countMoveTests) {
      test('Count Moves - ${t.betza}', () {
        PieceType pt = PieceType.fromBetza(t.betza);
        expect(pt.moves.length, t.num);
      });
    }
    for (MoveTest t in moveTests) {
      test('Move Test - ${t.betza}', () {
        final v = Variant(
          name: 'Test',
          startPosition: '1k6/8/8/8/3T4/8/8/6K1 w KQkq - 0 1',
          pieceTypes: {
            'K': PieceType.staticKing(),
            'T': PieceType.fromBetza(t.betza),
          },
        );
        final g = Game(variant: v);
        final moves = g
            .generateLegalMoves()
            .from(g.size.squareNumber('d4'))
            .map((e) => g.size.squareName(e.to))
            .toList();
        expect(moves, unorderedEquals(t.targets));
      });
    }
  });
  group('Betza.parse', () {
    test('parses single and multi-digit ranges', () {
      final w10 = Betza.parse('W10');
      expect(w10.length, 1);
      expect(w10.single.base, 'W');
      expect(w10.single.range, 10);
      expect(w10.single.toString(), 'W10');

      final w0 = Betza.parse('W0');
      expect(w0.length, 1);
      expect(w0.single.base, 'W');
      expect(w0.single.range, 0);
      expect(w0.single.toString(), 'W0');

      final w1 = Betza.parse('W1');
      expect(w1.length, 1);
      expect(w1.single.base, 'W');
      expect(w1.single.range, 1);
      expect(w1.single.toString(), 'W');

      final w100 = Betza.parse('W100');
      expect(w100.length, 1);
      expect(w100.single.base, 'W');
      expect(w100.single.range, 100);
      expect(w100.single.toString(), 'W100');

      final w02 = Betza.parse('W02');
      expect(w02.length, 1);
      expect(w02.single.base, 'W');
      expect(w02.single.range, 2);
      expect(w02.single.toString(), 'W2');
    });

    test('does not leak trailing digits into subsequent atoms', () {
      final w10n = Betza.parse('W10N');
      expect(w10n.length, 2);
      expect(w10n[0].base, 'W');
      expect(w10n[0].range, 10);
      expect(w10n[1].base, 'N');
      expect(w10n[1].range, 1);
    });

    test('parses B10ND atoms and move definitions', () {
      final atoms = Betza.parse('B10ND');
      expect(atoms.length, 3);
      expect(atoms[0].base, 'F');
      expect(atoms[0].range, 10);
      expect(atoms[1].base, 'N');
      expect(atoms[1].range, 1);
      expect(atoms[2].base, 'D');
      expect(atoms[2].range, 1);

      final pt = PieceType.fromBetza('B10ND');
      expect(pt.moves.length, 16);
      final stdMoves = pt.moves.whereType<StandardMoveDefinition>().toList();
      expect(stdMoves.length, 16);
      expect(
        stdMoves.where((m) => m.range == 10).length,
        4,
      );
      expect(
        stdMoves.where((m) => m.range == 1).length,
        12,
      );
    });

    test('parses tuple atoms with multi-digit ranges', () {
      final a = Betza.parse('(4,1)10');
      expect(a.length, 1);
      expect(a.single.base, '(4,1)');
      expect(a.single.range, 10);
      expect(a.single.toString(), '(4,1)10');

      final b = Betza.parse('(10,1)12');
      expect(b.length, 1);
      expect(b.single.base, '(10,1)');
      expect(b.single.range, 12);
      expect(b.single.toString(), '(10,1)12');
    });

    test('parses fmWfceFifmW12 and PieceType.longMovePawn(10)', () {
      final atoms = Betza.parse('fmWfceFifmW12');
      expect(atoms.length, 3);
      expect(atoms[0].base, 'W');
      expect(atoms[0].dirMods, ['f']);
      expect(atoms[0].funcMods, isEmpty);
      expect(atoms[0].modality, Modality.quiet);
      expect(atoms[0].range, 1);

      expect(atoms[1].base, 'F');
      expect(atoms[1].dirMods, ['f']);
      expect(atoms[1].funcMods, ['e']);
      expect(atoms[1].modality, Modality.capture);
      expect(atoms[1].range, 1);

      expect(atoms[2].base, 'W');
      expect(atoms[2].dirMods, ['f']);
      expect(atoms[2].funcMods, ['i']);
      expect(atoms[2].modality, Modality.quiet);
      expect(atoms[2].range, 12);

      final pawn = PieceType.longMovePawn(10);
      final stdMoves = pawn.moves.whereType<StandardMoveDefinition>().toList();
      expect(stdMoves.length, 4);
      final longMoves = stdMoves.where((m) => m.range == 10).toList();
      expect(longMoves.length, 1);
      expect(longMoves.single.firstOnly, isTrue);
      expect(longMoves.single.modality, Modality.quiet);
    });

    test('toString round-trip and edge cases', () {
      for (final betza in ['W10', 'W0', 'W', '(4,1)10', '(10,1)12', 'mfiW12']) {
        final parsed = Betza.parse(betza);
        expect(parsed.length, 1);
        final str = parsed.single.toString();
        expect(str, betza);
        final reparsed = Betza.parse(str);
        expect(reparsed.length, 1);
        expect(reparsed.single.base, parsed.single.base);
        expect(reparsed.single.range, parsed.single.range);
        expect(reparsed.single.dirMods, parsed.single.dirMods);
        expect(reparsed.single.funcMods, parsed.single.funcMods);
        expect(reparsed.single.modality, parsed.single.modality);
      }

      expect(Betza.parse(''), isEmpty);
      expect(Betza.parse('10'), isEmpty);

      final leadingDigits = Betza.parse('10W');
      expect(leadingDigits.length, 1);
      expect(leadingDigits.single.base, 'W');
      expect(leadingDigits.single.range, 1);
    });
  });

  group('Multi-digit range move generation (12x12)', () {
    test('W10 on 12x12 board reaches 10 squares and stops before 11th', () {
      final v = Variant(
        name: 'Test 12x12 W10',
        boardSize: const BoardSize(12, 12),
        startPosition: '1k4K5/12/12/12/12/12/12/12/12/12/12/T11 w - - 0 1',
        pieceTypes: {
          'K': PieceType.staticKing(),
          'T': PieceType.fromBetza('W10'),
        },
      );
      final g = Game(variant: v);
      final moves = g
          .generateLegalMoves()
          .from(g.size.squareNumber('a1'))
          .map((e) => g.size.squareName(e.to))
          .toList();
      expect(
        moves,
        unorderedEquals([
          'a2',
          'a3',
          'a4',
          'a5',
          'a6',
          'a7',
          'a8',
          'a9',
          'a10',
          'a11',
          'b1',
          'c1',
          'd1',
          'e1',
          'f1',
          'g1',
          'h1',
          'i1',
          'j1',
          'k1',
        ]),
      );
      expect(moves, isNot(contains('a12')));
      expect(moves, isNot(contains('l1')));
    });

    test('(4,1)10 on 12x12 board rides multiple steps', () {
      final v = Variant(
        name: 'Test 12x12 (4,1)10',
        boardSize: const BoardSize(12, 12),
        startPosition: '1k4K5/12/12/12/12/12/12/12/12/12/12/T11 w - - 0 1',
        pieceTypes: {
          'K': PieceType.staticKing(),
          'T': PieceType.fromBetza('(4,1)10'),
        },
      );
      final g = Game(variant: v);
      final moves = g
          .generateLegalMoves()
          .from(g.size.squareNumber('a1'))
          .map((e) => g.size.squareName(e.to))
          .toList();
      expect(moves, unorderedEquals(['e2', 'i3', 'b5', 'c9']));
    });

    test(
      'PieceType.longMovePawn(10) on 12x12 allows 10-square first move and 1-square second move',
      () {
        final v = Variant(
          name: 'Test 12x12 LongMovePawn',
          boardSize: const BoardSize(12, 12),
          promotionOptions: PromotionOptions.none,
          startPosition: '1k4K5/12/12/12/12/12/12/12/12/12/12/P11 w - - 0 1',
          pieceTypes: {
            'K': PieceType.king(),
            'P': PieceType.longMovePawn(10),
          },
        );
        final g = Game(variant: v);
        final firstMoves = g
            .generateLegalMoves()
            .from(g.size.squareNumber('a1'))
            .map((e) => g.size.squareName(e.to))
            .toSet();
        expect(
          firstMoves,
          equals({
            'a2',
            'a3',
            'a4',
            'a5',
            'a6',
            'a7',
            'a8',
            'a9',
            'a10',
            'a11',
          }),
        );
        expect(firstMoves, isNot(contains('a12')));

        expect(g.makeMove(g.getMove('a1a2')!), isTrue);
        expect(g.makeMove(g.getMove('b12a12')!), isTrue);

        final secondMoves = g
            .generateLegalMoves()
            .from(g.size.squareNumber('a2'))
            .map((e) => g.size.squareName(e.to))
            .toList();
        expect(secondMoves, equals(['a3']));
      },
    );
  });
}

class CountMovesTest {
  final String betza;
  final int num;
  const CountMovesTest(this.betza, this.num);
}

class MoveTest {
  final String betza;
  final List<String> targets;
  const MoveTest(this.betza, this.targets);
}
