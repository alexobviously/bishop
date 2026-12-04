import 'package:bishop/bishop.dart';
import 'package:test/test.dart';

void main() {
  group('Teleportation', () {
    final v = Variant(
      name: 'Pseudo-duck',
      startPosition: 'b3/4/4/3B w - - 0 1',
      boardSize: const BoardSize(4, 4),
      pieceTypes: {
        'M': PieceType.fromBetza('m*'),
        'C': PieceType.fromBetza('c*'),
        'B': PieceType.fromBetza('*'),
      },
    );
    test('Move Definitions', () {
      final a = PieceType.fromBetza('*');
      expect(a.moves.length, 1);
      expect(a.moves.first, isA<TeleportMoveDefinition>());
      expect(a.moves.first.modality, Modality.both);

      final b = PieceType.fromBetza('m*cfhN');
      expect(b.moves.length, 5);
      expect(b.moves.first, isA<TeleportMoveDefinition>());
      expect(b.moves.first.modality, Modality.quiet);
      expect(b.moves.last, isA<StandardMoveDefinition>());
    });
    test('Quiet', () {
      final g = Game(variant: v, fen: 'bbbb/4/4/3M w - - 0 1');
      final moves = g.generateLegalMoves();
      expect(moves.length, 11);
    });
    test('Capture', () {
      final g = Game(variant: v, fen: 'bbbb/4/4/3C w - - 0 1');
      final moves = g.generateLegalMoves();
      expect(moves.length, 4);
    });
    test('Both', () {
      final g = Game(variant: v, fen: 'bbbb/4/4/3B w - - 0 1');
      final moves = g.generateLegalMoves();
      expect(moves.length, 15);
    });
    test('Mix', () {
      final g = Game(variant: v, fen: 'bbbb/4/4/2CM w - - 0 1');
      final moves = g.generateLegalMoves();
      expect(moves.length, 14);
    });

    const pseudoLegal = MoveGenParams(
      captures: true,
      quiet: true,
      castling: false,
      legal: false,
    );

    test(
      'Pseudo-legal piece moves exclude off-board squares (Quiet / Capture / Both)',
      () {
        // Quiet-only (m*): 11 empty squares on 4x4, zero off-board
        final gM = Game(variant: v, fen: 'bbbb/4/4/3M w - - 0 1');
        final d1 = gM.size.squareNumber('d1');
        final mMoves = gM.generatePieceMoves(d1, pseudoLegal);
        expect(mMoves.length, 11);
        expect(mMoves.every((m) => gM.size.onBoard(m.to)), isTrue);
        expect(mMoves.any((m) => m.to == d1), isFalse);

        // Capture-only (c*): 4 enemy pieces on 4x4, zero off-board
        final gC = Game(variant: v, fen: 'bbbb/4/4/3C w - - 0 1');
        final cMoves = gC.generatePieceMoves(d1, pseudoLegal);
        expect(cMoves.length, 4);
        expect(cMoves.every((m) => gC.size.onBoard(m.to)), isTrue);
        expect(cMoves.any((m) => m.to == d1), isFalse);

        // Both (*): 11 quiet + 4 captures = 15 on 4x4, zero off-board
        final gB = Game(variant: v, fen: 'bbbb/4/4/3B w - - 0 1');
        final bMoves = gB.generatePieceMoves(d1, pseudoLegal);
        expect(bMoves.length, 15);
        expect(bMoves.every((m) => gB.size.onBoard(m.to)), isTrue);
        expect(bMoves.any((m) => m.to == d1), isFalse);
      },
    );

    test('Player moves with legal: false exclude off-board squares', () {
      final gMix = Game(variant: v, fen: 'bbbb/4/4/2CM w - - 0 1');
      final moves = gMix.generatePlayerMoves(Bishop.white, pseudoLegal);
      // C: 4 captures; M: 10 empty squares (c1 and d1 occupied) => 14 total
      expect(moves.length, 14);
      expect(moves.every((m) => gMix.size.onBoard(m.to)), isTrue);
    });

    test(
      'Premoves exclude off-board squares across all teleport modalities',
      () {
        // On 4x4, ignorePieces: true => 16 - 1 = 15 on-board destinations for m*, c*, and *
        for (final fen in [
          'bbbb/4/4/3M w - - 0 1',
          'bbbb/4/4/3C w - - 0 1',
          'bbbb/4/4/3B w - - 0 1',
        ]) {
          final g = Game(variant: v, fen: fen);
          final d1 = g.size.squareNumber('d1');
          final expectedDests = {
            for (int i = 0; i < g.size.numIndices; i++)
              if (g.size.onBoard(SquareIndex(i)) && SquareIndex(i) != d1)
                SquareIndex(i),
          };

          final piecePremoves = g.generatePieceMoves(
            d1,
            MoveGenParams.premoves,
          );
          expect(piecePremoves.length, 15, reason: 'piece premoves for $fen');
          expect(piecePremoves.every((m) => g.size.onBoard(m.to)), isTrue);
          expect(piecePremoves.any((m) => m.to == d1), isFalse);
          expect(piecePremoves.map((m) => m.to).toSet(), expectedDests);

          final playerPremoves = g.generatePlayerMoves(
            Bishop.white,
            MoveGenParams.premoves,
          );
          expect(playerPremoves.length, 15, reason: 'player premoves for $fen');
          expect(playerPremoves.every((m) => g.size.onBoard(m.to)), isTrue);
          expect(playerPremoves.map((m) => m.to).toSet(), expectedDests);
        }

        // Game.generatePremoves() generates premoves for state.turn.opponent
        final gOpp = Game(variant: v, fen: 'bbbb/4/4/3B b - - 0 1');
        final oppPremoves = gOpp.generatePremoves();
        expect(oppPremoves.length, 15);
        expect(oppPremoves.every((m) => gOpp.size.onBoard(m.to)), isTrue);
      },
    );

    test('Attacks (legal: false) exclude off-board squares', () {
      final gB = Game(variant: v, fen: 'bbbb/4/4/3B w - - 0 1');
      final d1 = gB.size.squareNumber('d1');
      final attacks = gB.generatePieceMoves(d1, MoveGenParams.attacks);
      expect(attacks.length, 15);
      expect(attacks.every((m) => gB.size.onBoard(m.to)), isTrue);

      final offBoardSq = gB.size.square(4, 0); // first padding index on rank 1
      expect(gB.size.onBoard(offBoardSq), isFalse);
      final offBoardAttacks = gB.generatePieceMoves(
        d1,
        MoveGenParams.squareAttacks(offBoardSq),
      );
      expect(offBoardAttacks, isEmpty);
    });

    test('Off-board exclusion across square and rectangular board sizes', () {
      final cases =
          <({BoardSize size, String fen, String sq, int expectedQuietAndCap})>[
            (
              size: const BoardSize(4, 4),
              fen: 'b3/4/4/3B w - - 0 1',
              sq: 'd1',
              expectedQuietAndCap: 15, // 4*4 - 1
            ),
            (
              size: const BoardSize(8, 8),
              fen: 'b7/8/8/8/8/8/8/3B4 w - - 0 1',
              sq: 'd1',
              expectedQuietAndCap: 63, // 8*8 - 1
            ),
            (
              size: const BoardSize(10, 8),
              fen: 'b9/10/10/10/10/10/10/4B5 w - - 0 1',
              sq: 'e1',
              expectedQuietAndCap: 79, // 10*8 - 1
            ),
            (
              size: const BoardSize(5, 6),
              fen: 'b4/5/5/5/5/2B2 w - - 0 1',
              sq: 'c1',
              expectedQuietAndCap: 29, // 5*6 - 1
            ),
            (
              size: const BoardSize(1, 3),
              fen: 'b/1/B w - - 0 1',
              sq: 'a1',
              expectedQuietAndCap: 2, // 1*3 - 1
            ),
            (
              size: const BoardSize(3, 1),
              fen: 'b1B w - - 0 1',
              sq: 'c1',
              expectedQuietAndCap: 2, // 3*1 - 1
            ),
          ];

      for (final c in cases) {
        final variant = Variant(
          name: 'Teleport ${c.size.simpleString}',
          startPosition: c.fen,
          boardSize: c.size,
          pieceTypes: {
            'M': PieceType.fromBetza('m*'),
            'C': PieceType.fromBetza('c*'),
            'B': PieceType.fromBetza('*'),
          },
        );
        final g = Game(variant: variant);
        final fromSq = g.size.squareNumber(c.sq);
        final expectedDests = {
          for (int i = 0; i < g.size.numIndices; i++)
            if (g.size.onBoard(SquareIndex(i)) && SquareIndex(i) != fromSq)
              SquareIndex(i),
        };

        final pieceMoves = g.generatePieceMoves(fromSq, pseudoLegal);
        expect(
          pieceMoves.length,
          c.expectedQuietAndCap,
          reason: c.size.simpleString,
        );
        expect(pieceMoves.every((m) => g.size.onBoard(m.to)), isTrue);
        expect(pieceMoves.map((m) => m.to).toSet(), expectedDests);

        final playerMoves = g.generatePlayerMoves(Bishop.white, pseudoLegal);
        expect(
          playerMoves.length,
          c.expectedQuietAndCap,
          reason: c.size.simpleString,
        );
        expect(playerMoves.every((m) => g.size.onBoard(m.to)), isTrue);
        expect(playerMoves.map((m) => m.to).toSet(), expectedDests);

        final premoves = g.generatePlayerMoves(
          Bishop.white,
          MoveGenParams.premoves,
        );
        expect(
          premoves.length,
          c.expectedQuietAndCap,
          reason: '${c.size.simpleString} premoves',
        );
        expect(premoves.every((m) => g.size.onBoard(m.to)), isTrue);
        expect(premoves.map((m) => m.to).toSet(), expectedDests);

        // Also check quiet-only m* on rectangular 5x6 with 1 enemy piece:
        // 28 quiet (legal: false), 29 premoves
        if (c.size == const BoardSize(5, 6)) {
          final gM = Game(variant: variant, fen: 'b4/5/5/5/5/2M2 w - - 0 1');
          final mMoves = gM.generatePieceMoves(fromSq, pseudoLegal);
          expect(mMoves.length, 28);
          expect(mMoves.every((m) => gM.size.onBoard(m.to)), isTrue);
          final mPremoves = gM.generatePieceMoves(
            fromSq,
            MoveGenParams.premoves,
          );
          expect(mPremoves.length, 29);
          expect(mPremoves.every((m) => gM.size.onBoard(m.to)), isTrue);
        }
      }
    });
  });
}
