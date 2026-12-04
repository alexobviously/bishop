import 'package:bishop/bishop.dart';
import 'package:test/test.dart';

void main() {
  group('Gating', () {
    test('Flex - Simple', () {
      final g = Game(variant: CommonVariants.seirawan());
      final m = g
          .generateLegalMoves()
          .from(g.size.squareNumber('b1'))
          .to(g.size.squareNumber('a3'));
      expect(m.length, 3);
      expect(m.gatingMoves.length, 2);
      g.makeMoveString('b1a3/h');
      expect(g.state.pieceOnSquare('b1'), 'H');
      expect(g.state.pieceOnSquare('a3'), 'N');
      g.undo();
      g.makeMoveString('b1a3');
      expect(g.state.pieceOnSquare('b1'), '.');
      expect(g.state.pieceOnSquare('a3'), 'N');
    });

    test('Flex - Duplicate pieces in gate', () {
      final g = Game(
        variant: CommonVariants.seirawan(),
        fen:
            'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR[HHEhh] w '
            'KQkqABCDEFGHabcdefgh - 0 1',
      );
      expect(g.gateSymbols[Bishop.white], ['H', 'H', 'E']);
      expect(g.makeMoveString('b1a3/h'), isTrue);
      expect(g.state.pieceOnSquare('b1'), 'H');
      expect(g.state.pieceOnSquare('a3'), 'N');
      expect(g.gateSymbols[Bishop.white], ['H', 'E']);

      expect(g.makeMoveString('b8a6/h'), isTrue);
      expect(g.state.pieceOnSquare('b8'), 'h');
      expect(g.state.pieceOnSquare('a6'), 'n');
      expect(g.gateSymbols[Bishop.black], ['h']);

      g.undo();
      expect(g.gateSymbols[Bishop.black], ['h', 'h']);
      g.undo();
      expect(g.gateSymbols[Bishop.white], ['H', 'H', 'E']);
    });

    test('Fixed - Duplicate pieces in gate', () {
      final g = Game(
        variant: Musketeer.variant(),
        fen: Musketeer.fen(whiteGate: '1A4AC', blackGate: '1a4ac'),
      );
      expect(g.state.gates![Bishop.white].length, g.size.h);
      expect(
        g.gateSymbols[Bishop.white],
        ['.', 'A', '.', '.', '.', '.', 'A', 'C'],
      );

      expect(g.makeMoveString('b1c3'), isTrue);
      expect(g.state.pieceOnSquare('b1'), 'A');
      expect(g.state.pieceOnSquare('c3'), 'N');
      expect(g.state.gates![Bishop.white].length, g.size.h);
      expect(g.state.gates![Bishop.white][1], PieceKind.none);
      expect(
        g.gateSymbols[Bishop.white],
        ['.', '.', '.', '.', '.', '.', 'A', 'C'],
      );

      expect(g.makeMoveString('b8c6'), isTrue);
      expect(g.state.pieceOnSquare('b8'), 'a');
      expect(g.state.pieceOnSquare('c6'), 'n');
      expect(g.state.gates![Bishop.black].length, g.size.h);
      expect(g.state.gates![Bishop.black][1], PieceKind.none);
      expect(
        g.gateSymbols[Bishop.black],
        ['.', '.', '.', '.', '.', '.', 'a', 'c'],
      );

      expect(g.makeMoveString('g1f3'), isTrue);
      expect(g.state.pieceOnSquare('g1'), 'A');
      expect(g.state.pieceOnSquare('f3'), 'N');
      expect(g.state.gates![Bishop.white].length, g.size.h);
      expect(
        g.gateSymbols[Bishop.white],
        ['.', '.', '.', '.', '.', '.', '.', 'C'],
      );
    });

    test('Flex - Castling with duplicate pieces and dropOnRookSquare', () {
      final g = Game(
        variant: CommonVariants.seirawan(),
        fen:
            'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQK2R[HHEhe] w '
            'KQkqABCDEFGHabcdefgh - 0 1',
      );
      expect(g.makeMoveString('e1g1/hh1'), isTrue);
      expect(
        ['e1', 'f1', 'g1', 'h1'].map((e) => g.state.pieceOnSquare(e)),
        orderedEquals(['.', 'R', 'K', 'H']),
      );
      expect(g.gateSymbols[Bishop.white], ['H', 'E']);

      g.undo();
      expect(g.makeMoveString('e1g1/he1'), isTrue);
      expect(
        ['e1', 'f1', 'g1', 'h1'].map((e) => g.state.pieceOnSquare(e)),
        orderedEquals(['H', 'R', 'K', '.']),
      );
      expect(g.gateSymbols[Bishop.white], ['H', 'E']);
    });

    test('Fixed - Castling with dropOnRookSquare', () {
      final g = Game(
        variant: Musketeer.variant(),
        fen:
            '8/rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQK2R/4E1EC w '
            'KQkq - 0 1',
      );
      final castlingMoves = g
          .generateLegalMoves()
          .from(g.size.squareNumber('e1'))
          .castlingMoves
          .whereType<GatingMove>()
          .toList();

      final rookSquareMove = castlingMoves.firstWhere(
        (m) => m.dropOnRookSquare,
      );
      expect(g.makeMove(rookSquareMove), isTrue);
      expect(
        ['e1', 'f1', 'g1', 'h1'].map((e) => g.state.pieceOnSquare(e)),
        orderedEquals(['.', 'R', 'K', 'E']),
      );
      expect(g.state.gates![Bishop.white].length, g.size.h);
      expect(g.state.gates![Bishop.white][4], PieceKind.none);
      expect(
        g.gateSymbols[Bishop.white],
        ['.', '.', '.', '.', '.', '.', 'E', 'C'],
      );

      g.undo();
      final kingSquareMove = castlingMoves.firstWhere(
        (m) => !m.dropOnRookSquare,
      );
      expect(g.makeMove(kingSquareMove), isTrue);
      expect(
        ['e1', 'f1', 'g1', 'h1'].map((e) => g.state.pieceOnSquare(e)),
        orderedEquals(['E', 'R', 'K', '.']),
      );
      expect(g.state.gates![Bishop.white].length, g.size.h);
      expect(g.state.gates![Bishop.white][4], PieceKind.none);
      expect(
        g.gateSymbols[Bishop.white],
        ['.', '.', '.', '.', '.', '.', 'E', 'C'],
      );
    });
  });
  test('Flex - Castling', () {
    final g = Game(
      variant: CommonVariants.seirawan(),
      fen:
          'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQK2R[HEhe] w '
          'KQkqABCDEFGHabcdefgh - 0 1',
    );
    final m = g
        .generateLegalMoves()
        .from(g.size.squareNumber('e1'))
        .castlingMoves;
    expect(m.length, 5);
    g.makeMoveString('e1g1/ee1');
    expect(
      ['e1', 'f1', 'g1', 'h1'].map((e) => g.state.pieceOnSquare(e)),
      orderedEquals(['E', 'R', 'K', '.']),
    );
    g.undo();
    g.makeMoveString('e1g1/hh1');
    expect(
      ['e1', 'f1', 'g1', 'h1'].map((e) => g.state.pieceOnSquare(e)),
      orderedEquals(['.', 'R', 'K', 'H']),
    );
  });
}
