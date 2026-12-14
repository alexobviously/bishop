import 'package:bishop/bishop.dart';
import 'package:test/test.dart';

void main() {
  group('Hand exclusions (#58)', () {
    test('excluded pieces are not added to hand on capture, others are', () {
      final g = Game(
        variant: Variant.dragonfly(),
        fen: '3k3/7/4n2/2p4/3P3/7/3K3[] w - - 0 1',
      );
      // White pawn captures Black pawn: P is excluded from hand
      expect(g.makeMoveString('d3c4'), isTrue);
      expect(g.handSymbols[Bishop.white], isEmpty);
      expect(g.handSymbols[Bishop.black], isEmpty);

      // Black knight captures White pawn: P is excluded from hand
      expect(g.makeMoveString('e5c4'), isTrue);
      expect(g.handSymbols[Bishop.black], isEmpty);
    });

    test('non-excluded captured pieces enter capturing player hand', () {
      final g = Game(
        variant: Variant.dragonfly(),
        fen: '3k3/7/7/3n3/2P4/7/3K3[] w - - 0 1',
      );
      expect(g.makeMoveString('c3d4'), isTrue);
      expect(g.handSymbols[Bishop.white], equals(['N']));
      expect(g.handSymbols[Bishop.black], isEmpty);
    });
  });

  group('Promote from hand (#64)', () {
    test('Dragonfly: pawn blocked from 7th rank when opponent hand is empty', () {
      final g = Game(
        variant: Variant.dragonfly(),
        fen: '3k3/P6/7/7/7/7/3K3[RN] w - - 0 1',
      );
      // White has RN in own hand, but Black's hand is empty -> cannot promote
      final pawnMoves = g
          .generateLegalMoves()
          .from(g.size.squareNumber('a6'));
      expect(pawnMoves, isEmpty);
    });

    test(
      'Dragonfly: pawn promotes only to pieces in opponent hand and consumes them',
      () {
        final g = Game(
          variant: Variant.dragonfly(),
          fen: '3k3/P6/7/7/7/7/3K3[rn] w - - 0 1',
        );
        final pawnMoves = g
            .generateLegalMoves()
            .from(g.size.squareNumber('a6'));
        expect(
          pawnMoves.map(g.toAlgebraic),
          unorderedEquals(['a6a7r', 'a6a7n']),
        );

        // Promote to rook: consumes 'r' from Black's hand
        expect(g.makeMoveString('a6a7r'), isTrue);
        expect(g.handSymbols[Bishop.black], equals(['n']));
        expect(g.board[g.size.squareNumber('a7')].hasInternalType, isFalse);

        // Undo restores Black's hand and piece counts
        g.undo();
        expect(g.handSymbols[Bishop.black], unorderedEquals(['r', 'n']));
      },
    );

    test(
      'Dragonfly: capturing a hand-promoted piece puts that piece (not pawn) in hand',
      () {
        // White pawn on a6 promotes to rook using Black's hand [r],
        // then Black rook on g7 captures the promoted rook on a7.
        final g = Game(
          variant: Variant.dragonfly(),
          fen: '6r/P6/3k3/7/7/7/3K3[r] w - - 0 1',
        );
        expect(g.makeMoveString('a6a7r'), isTrue);
        expect(g.handSymbols[Bishop.black], isEmpty);

        // Black captures the promoted rook -> Black gets 'r' back in hand (not excluded 'p')!
        expect(g.makeMoveString('g7a7'), isTrue);
        expect(g.handSymbols[Bishop.black], equals(['r']));
      },
    );

    test('promote from own hand (default HandPromotion) consumes own hand', () {
      final ownHandVariant = Variant.crazyhouse().copyWith(
        name: 'OwnHandPromo',
        promotionOptions: PromotionOptions.fromHand(),
      );
      final g = Game(
        variant: ownHandVariant,
        fen: '4k3/P7/8/8/8/8/8/4K3[BNq] w - - 0 1',
      );
      final pawnMoves = g
          .generateLegalMoves()
          .from(g.size.squareNumber('a7'));
      expect(
        pawnMoves.map(g.toAlgebraic),
        unorderedEquals(['a7a8b', 'a7a8n']),
      );

      final beforeEval = g.evaluate(Bishop.white);
      expect(g.makeMoveString('a7a8n'), isTrue);
      expect(g.handSymbols[Bishop.white], equals(['B']));
      // Piece count parity: pawn (-100) removed, knight moved from hand to board
      // (so knight board+hand count is unchanged, handBonus (-25) lost).
      expect(
        g.evaluate(Bishop.white),
        equals(beforeEval - 100 - Bishop.handBonusValue),
      );
    });

    test('optional HandPromotion allows advancing without promoting when hand is empty', () {
      final optVariant = Variant.dragonfly().copyWith(
        promotionOptions: PromotionOptions.fromHand(
          useOpponentHand: true,
          optional: true,
        ),
      );
      final g = Game(
        variant: optVariant,
        fen: '3k3/P6/7/7/7/7/3K3[] w - - 0 1',
      );
      final pawnMoves = g
          .generateLegalMoves()
          .from(g.size.squareNumber('a6'));
      expect(pawnMoves.map(g.toAlgebraic), equals(['a6a7']));
    });
  });

  group('Dragonfly variant', () {
    test('start position, castling, drops, and engine search work', () async {
      final g = Game(variant: Variant.dragonfly());
      expect(g.size, equals(const BoardSize(7, 7)));
      expect(g.variant.name, equals('Dragonfly'));
      expect(g.generateLegalMoves(), isNotEmpty);

      // Castling on 7x7 board (d1 -> f1 kingside, d1 -> b1 queenside)
      final castleGame = Game(
        variant: Variant.dragonfly(),
        fen: 'r2k2r/7/7/7/7/7/R2K2R[] w KQkq - 0 1',
      );
      final kingMoves = castleGame
          .generateLegalMoves()
          .from(castleGame.size.squareNumber('d1'))
          .map(castleGame.toAlgebraic);
      expect(kingMoves, containsAll(['d1f1', 'd1b1']));

      // Engine can search and play a legal move
      final res = await Engine(game: g).search(maxDepth: 2);
      expect(res.hasMove, isTrue);
      expect(g.makeMove(res.move!), isTrue);
    });

    test('JSON serialisation round-trip preserves excludedPieces and HandPromotion', () {
      final original = Variant.dragonfly();
      final json = original.toJson();
      final restored = Variant.fromJson(json);

      expect(restored.handOptions.excludedPieces, equals(['P']));
      expect(restored.promotionOptions, isA<HandPromotion>());
      final promo = restored.promotionOptions as HandPromotion;
      expect(promo.useOpponentHand, isTrue);
      expect(promo.consumeFromHand, isTrue);
      expect(promo.setInternalType, isFalse);

      // Verify restored variant behaves identically
      final g = Game(
        variant: restored,
        fen: '3k3/P6/7/7/7/7/3K3[r] w - - 0 1',
      );
      expect(
        g.generateLegalMoves().from(g.size.squareNumber('a6')).map(g.toAlgebraic),
        equals(['a6a7r']),
      );
    });
  });
}
