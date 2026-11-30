import 'dart:convert';

import 'package:bishop/bishop.dart';
import 'package:test/test.dart';

void main() {
  group('Actions', () {
    test('Explosion', () {
      final g = Game(
        variant: Variant.atomic(),
        fen: '4k3/8/1nn5/2pp4/4P3/8/8/4K3 w - - 0 1',
      );
      g.makeMoveString('e4d5');
      expect(g.state.blackPieceCount, 3);
      expect(g.state.whitePieceCount, 1);
    });
    test('Explosion - Don\'t explode pawn', () {
      final g = Game(
        variant: Variant.atomic(),
        fen: 'r1bk3r/pp3ppp/n1pppq1n/4N3/7Q/4P3/PP1P1PPP/RNBK3R w - - 2 10',
      );
      g.makeMoveString('e5f7');
      expect(g.fen, 'r1bk3r/pp4pp/n1ppp2n/8/7Q/4P3/PP1P1PPP/RNBK3R b - - 0 10');
    });
    test('Add to Hand', () {
      final g = Game(
        variant: MiscVariants.spawn(),
        fen: '4k3/8/8/8/8/8/8/4K3 w - - 0 1',
      );
      g.makeMoveString('e1e2');
      expect(g.state.hands![Bishop.white].length, 1);
    });

    test('Remove from Hand', () {
      final g = Game(
        variant: Variant.standard().copyWith(
          handOptions: HandOptions.enabledOnly,
          actions: [Action(action: ActionDefinitions.removeFromHand('P'))],
        ),
        fen: '4k3/8/8/8/8/8/8/4K3[PPPP] w - - 0 1',
      );
      g.makeMoveString('e1e2');
      expect(g.state.hands![Bishop.white].length, 3);
    });
    test('Piece specific action doesn\'t execute for other pieces', () {
      final g = Game(
        variant: MiscVariants.spawn(),
        fen: '4k3/8/8/8/8/8/8/N3K3 w - - 0 1',
      );
      g.makeMoveString('a1c2');
      expect(g.state.hands![Bishop.white].length, 0);
    });
    test('Check Piece Count (Kinglet - win)', () {
      final g = Game(
        variant: MiscVariants.kinglet(),
        fen: '1Q6/8/1p6/3k4/4K3/P7/7N/7n w - - 0 1',
      );
      g.makeMultipleMoves(['e4d5', 'b6b5', 'b8b5']);
      expect(g.result, isA<WonGameElimination>());
      expect(g.winner, Bishop.white);
    });
    test('Check Piece Count (Kinglet - invalid)', () {
      final g = Game(
        variant: MiscVariants.kinglet(),
        fen: '8/PP6/8/8/8/1p6/7N/7n w - - 0 1',
      );
      g.makeMultipleMoves(['a7a8k', 'b3b2']);
      expect(
        g.state.pieces[Piece.from(
          g.variant.pieceIndexLookup['K']!,
          .white,
        ).value],
        1,
      );
      expect(
        g.generateLegalMoves().from(g.size.squareNumber('b7')).length,
        0,
      );
    });
    test('Check Piece Count (Three Kings - win)', () {
      final g = Game(
        variant: MiscVariants.threeKings(),
        fen: '1k6/2k5/3k4/8/8/R5n1/R7/RKK4K b - - 0 1',
      );
      g.makeMoveString('g3h1');
      expect(g.result, isA<WonGameElimination>());
      expect(g.winner, Bishop.black);
    });
    test('Check Piece Count (Three Kings x Atomic - invalid)', () {
      final tk = MiscVariants.threeKings();
      final g = Game(
        variant: tk.withAction(ActionExplosionRadius(1), first: true),
        fen: '1k5r/2k4r/8/3k4/3K4/R7/R7/RK5K w - - 0 1',
      );
      expect(g.makeMoveString('d4d5'), false);
    });
    test('Immortality (piece type)', () {
      final v = Variant.standard().withAction(
        ActionImmortality(pieceType: 'B'),
      );
      final g = Game(variant: v, fen: '7k/8/3b4/8/4N3/8/8/7K w - - 0 1');
      final moves = g.generateLegalMoves();
      expect(moves.captures.length, 0);
    });
    test('Transfer Ownership (Andernach)', () {
      final g = Game(variant: MiscVariants.andernach());
      g.makeMultipleMoves(['e2e4', 'd7d5', 'e4d5']);
      expect(g.state.pieceOnSquare('d5'), 'p');
      g.makeMultipleMoves(['c8g4', 'd1g4']);
      expect(g.state.pieceOnSquare('g4'), 'q');
      g.makeMultipleMoves(['b8a6', 'b2b4', 'a6b4']);
      expect(g.state.pieceOnSquare('b4'), 'N');
    });
    test('Transfer Ownership (quiet, promo)', () {
      final g = Game(
        variant: Variant.standard().withAction(ActionTransferOwnership()),
        fen: '8/1k3P2/8/8/8/8/3K4/8 w - - 0 1',
      );
      g.makeMoveString('f7f8b');
      expect(g.state.pieceOnSquare('f8'), 'b');
    });
    test('ActionCheckPieceCount scoped to specific Colour', () {
      final blackScoped = Variant.standard().withAction(
        ActionCheckPieceCount(pieceType: 'N', count: 1, player: .black),
      );
      final g1 = Game(
        variant: blackScoped,
        fen: '4k3/8/8/8/8/4n3/4Q3/4K3 w - - 0 1',
      );
      expect(g1.makeMoveString('e2e3'), isTrue);
      expect(g1.result, isA<WonGameElimination>());
      expect(g1.winner, Colour.white);

      final whiteScoped = Variant.standard().withAction(
        ActionCheckPieceCount(pieceType: 'N', count: 1, player: .white),
      );
      final g2 = Game(
        variant: whiteScoped,
        fen: '4k3/8/8/8/4N3/4r3/8/4K3 b - - 0 1',
      );
      expect(g2.makeMoveString('e3e4'), isTrue);
      expect(g2.result, isA<WonGameElimination>());
      expect(g2.winner, Colour.black);

      final g3 = Game(
        variant: whiteScoped,
        fen: '4k3/8/8/8/4n3/4Q3/4N3/4K3 w - - 0 1',
      );
      expect(g3.makeMoveString('e3e4'), isTrue);
      expect(g3.result, isNull);
    });
    test('CheckPieceCountAdapter JSON export & build round-trip', () {
      final whiteAction = ActionCheckPieceCount(
        pieceType: 'P',
        count: 2,
        player: .white,
      );
      final whiteExported = BishopSerialisation.export<Action>(
        whiteAction,
      ) as Map<String, dynamic>;
      expect(whiteExported['id'], 'bishop.action.checkPieceCount');
      expect(whiteExported['player'], Colour.white.value);
      expect(whiteExported['count'], 2);
      final whiteDecoded =
          jsonDecode(jsonEncode(whiteExported)) as Map<String, dynamic>;
      final whiteRebuilt = BishopSerialisation.build<Action>(
        whiteDecoded,
      ) as ActionCheckPieceCount;
      final Colour? whitePlayer = whiteRebuilt.player;
      expect(whitePlayer, Colour.white);
      expect(whiteRebuilt.pieceType, 'P');
      expect(whiteRebuilt.count, 2);

      final blackAction = ActionCheckPieceCount(
        pieceType: 'N',
        player: .black,
      );
      final blackExported = BishopSerialisation.export<Action>(
        blackAction,
      ) as Map<String, dynamic>;
      expect(blackExported['player'], Colour.black.value);
      final blackDecoded =
          jsonDecode(jsonEncode(blackExported)) as Map<String, dynamic>;
      final blackRebuilt = BishopSerialisation.build<Action>(
        blackDecoded,
      ) as ActionCheckPieceCount;
      expect(blackRebuilt.player, Colour.black);

      final nullAction = ActionCheckPieceCount(pieceType: 'K');
      final nullExported = BishopSerialisation.export<Action>(
        nullAction,
      ) as Map<String, dynamic>;
      expect(nullExported.containsKey('player'), isFalse);
      final nullRebuilt = BishopSerialisation.build<Action>(
        nullExported,
      ) as ActionCheckPieceCount;
      expect(nullRebuilt.player, isNull);

      final variant = Variant.standard().withAction(
        ActionCheckPieceCount(pieceType: 'Q', player: .black),
      );
      final variantJson =
          jsonDecode(jsonEncode(variant.toJson())) as Map<String, dynamic>;
      final rebuiltVariant = Variant.fromJson(variantJson);
      final rebuiltVariantAction =
          rebuiltVariant.actions.single as ActionCheckPieceCount;
      expect(rebuiltVariantAction.player, Colour.black);
    });
  });
  test('Fill Region (Kono)', () {
    final g = Game(
      variant: OtherGames.kono(),
      fen: 'PPPPP/4P/1P3/5/4p w - - 0 1',
    );
    g.makeMoveString('b3a4');
    expect(g.result, isA<WonGameEnteredRegion>());
    expect(g.winner, Bishop.white);
  });
  group('EffectModifySquare Zobrist', () {
    test('Clearing occupied square maintains Zobrist hash', () {
      final g = Game(variant: Variant.standard());
      final sq = g.size.squareNumber('e2');
      final newState = g.state.applyEffects(
        effects: [EffectModifySquare(sq, SquareContent.empty)],
        size: g.size,
        zobrist: g.zobrist,
      );
      expect(newState.board[sq].isEmpty, true);
      expect(newState.hash, isNot(g.state.hash));
      expect(newState.hash, g.zobrist.compute(newState));
    });

    test('Clearing already-empty square leaves Zobrist hash unchanged', () {
      final g = Game(variant: Variant.standard());
      final sq = g.size.squareNumber('e4');
      final newState = g.state.applyEffects(
        effects: [EffectModifySquare(sq, SquareContent.empty)],
        size: g.size,
        zobrist: g.zobrist,
      );
      expect(newState.board[sq].isEmpty, true);
      expect(newState.hash, g.state.hash);
      expect(newState.hash, g.zobrist.compute(newState));
    });

    test(
      'Replacing empty and occupied squares with non-empty piece maintains Zobrist hash',
      () {
        final g = Game(variant: Variant.standard());
        final emptySq = g.size.squareNumber('e4');
        final occupiedSq = g.size.squareNumber('d7');
        final whiteQueen = SquareContent.make(
          g.variant.pieceIndexLookup['Q']!,
          Bishop.white,
        );

        final s1 = g.state.applyEffects(
          effects: [EffectModifySquare(emptySq, whiteQueen)],
          size: g.size,
          zobrist: g.zobrist,
        );
        expect(s1.board[emptySq], whiteQueen);
        expect(s1.hash, g.zobrist.compute(s1));

        final s1Cleared = s1.applyEffects(
          effects: [EffectModifySquare(emptySq, SquareContent.empty)],
          size: g.size,
          zobrist: g.zobrist,
        );
        expect(s1Cleared.hash, g.state.hash);
        expect(s1Cleared.hash, g.zobrist.compute(s1Cleared));

        final s2 = g.state.applyEffects(
          effects: [EffectModifySquare(occupiedSq, whiteQueen)],
          size: g.size,
          zobrist: g.zobrist,
        );
        expect(s2.board[occupiedSq], whiteQueen);
        expect(s2.hash, g.zobrist.compute(s2));
      },
    );

    test('Atomic explosion and subsequent moves maintain Zobrist hash', () {
      final g = Game(
        variant: Variant.atomic(),
        fen: '4k3/8/1nn5/2pp4/4P3/8/8/4K3 w - - 0 1',
      );
      expect(g.state.hash, g.zobrist.compute(g.state));

      expect(g.makeMoveString('e4d5'), true);
      expect(g.state.hash, g.zobrist.compute(g.state));
      expect(
        g.state.hash,
        Game(variant: Variant.atomic(), fen: g.fen).state.hash,
      );

      for (final move in ['e8d7', 'e1d2', 'b6d5']) {
        expect(g.makeMoveString(move), true);
        expect(g.state.hash, g.zobrist.compute(g.state));
      }
    });

    test(
      'ActionTransferOwnership (Andernach) and ActionBlockOrigin (Joust) maintain Zobrist hash',
      () {
        final andernach = Game(variant: MiscVariants.andernach());
        for (final move in ['e2e4', 'd7d5', 'e4d5', 'c8g4', 'd1g4']) {
          expect(andernach.makeMoveString(move), true);
          expect(
            andernach.state.hash,
            andernach.zobrist.compute(andernach.state),
          );
        }

        final joust = Game(variant: OtherGames.joust());
        for (final move in ['d4f5', 'e5c4']) {
          expect(joust.makeMoveString(move), true);
          expect(joust.state.hash, joust.zobrist.compute(joust.state));
        }
      },
    );
  });
}
