import 'package:bishop/bishop.dart';
import 'package:test/test.dart';

void main() {
  group('Zobrist auxiliary indices', () {
    test(
      'castling and turn rows stay in auxiliary range for built-in variants',
      () {
        final variants = <Variant>[
          Variant.standard(),
          SmallVariants.mini(),
          SmallVariants.micro(),
          SmallVariants.nano(),
          Dobutsu.dobutsu(),
          LargeVariants.capablanca(),
          LargeVariants.grand(),
          Musketeer.variant(),
        ];

        for (final variant in variants) {
          final built = BuiltVariant.fromData(variant);
          final zobrist = Zobrist(built, Bishop.defaultSeed);
          final numIndices = built.boardSize.numIndices;

          expect(
            zobrist.castling,
            greaterThanOrEqualTo(numIndices),
            reason: '${variant.name}: castling row collides with board indices',
          );
          expect(
            zobrist.castling,
            lessThan(zobrist.dimX),
            reason: '${variant.name}: castling row exceeds dimX',
          );
          expect(
            zobrist.turn,
            greaterThanOrEqualTo(numIndices),
            reason: '${variant.name}: turn row collides with board indices',
          );
          expect(
            zobrist.turn,
            lessThan(zobrist.dimX),
            reason: '${variant.name}: turn row exceeds dimX',
          );
          expect(
            zobrist.castling,
            isNot(equals(zobrist.turn)),
            reason: '${variant.name}: castling and turn rows must be distinct',
          );
        }
      },
    );

    test(
      'small board with many piece types does not overflow Zobrist table',
      () {
        final smallManyPieces = Musketeer.variant().copyWith(
          name: 'Small Many Pieces',
          boardSize: const BoardSize(3, 3),
          startPosition: '2k/3/1K1 w - - 0 1',
          gatingMode: .none,
        );

        final game = Game(variant: smallManyPieces);
        final numIndices = game.size.numIndices;

        expect(game.zobrist.castling, greaterThanOrEqualTo(numIndices));
        expect(game.zobrist.castling, lessThan(game.zobrist.dimX));
        expect(game.zobrist.turn, greaterThanOrEqualTo(numIndices));
        expect(game.zobrist.turn, lessThan(game.zobrist.dimX));
        expect(game.zobrist.castling, isNot(equals(game.zobrist.turn)));

        expect(game.state.hash, equals(game.zobrist.compute(game.state)));
        expect(game.makeMoveString('b1a1'), isTrue);
        expect(game.state.hash, equals(game.zobrist.compute(game.state)));
        game.undo();
        expect(game.state.hash, equals(game.zobrist.compute(game.state)));
      },
    );

    test(
      'turn and epSquare on Musketeer g4 do not cancel out in Zobrist hash',
      () {
        final variant = Musketeer.variant();
        final g4 = variant.boardSize.squareNumber('g4');

        final whiteNoEp = Game(
          variant: variant,
          fen: '8/rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR/8 w KQkq - 0 1',
        );
        final blackEpG4 = Game(
          variant: variant,
          fen: '8/rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR/8 b KQkq g4 0 1',
        );

        expect(blackEpG4.state.epSquare, equals(g4));
        expect(
          blackEpG4.state.hash,
          isNot(equals(whiteNoEp.state.hash)),
        );
      },
    );

    test(
      'castling rights and pieces on Musketeer f4 stay independent in Zobrist hash',
      () {
        final variant = Musketeer.variant();
        final built = BuiltVariant.fromData(variant);
        final zobrist = Zobrist(built, Bishop.defaultSeed);
        final f4 = variant.boardSize.squareNumber('f4');

        // Confirm f4 is a valid on-board square and distinct from auxiliary rows.
        expect(variant.boardSize.onBoard(f4), isTrue);
        expect(zobrist.castling, isNot(equals(f4)));
        expect(zobrist.turn, isNot(equals(f4)));

        // Piece.from(kind 1, white) = 4 == CastlingRights.bk ('k')
        // Piece.from(kind 1, black) = 5 == CastlingRights.bothK ('Kk')
        // If castling == f4 (69), swapping piece colour and castling rights
        // between 4 and 5 would yield identical hashes.
        final whitePawnKk = Game(
          variant: variant,
          fen: '8/rnbqkbnr/pppppppp/8/8/5P2/8/PPPPPPPP/RNBQKBNR/8 w Kk - 0 1',
        );
        final blackPawnK = Game(
          variant: variant,
          fen: '8/rnbqkbnr/pppppppp/8/8/5p2/8/PPPPPPPP/RNBQKBNR/8 w k - 0 1',
        );
        expect(
          whitePawnKk.state.hash,
          isNot(equals(blackPawnK.state.hash)),
        );
      },
    );
  });
}
