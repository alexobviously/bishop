import 'package:bishop/bishop.dart';
import 'package:test/test.dart';

class _TestCustomMove extends Move {
  @override
  final SquareIndex from;

  @override
  final SquareIndex to;

  @override
  final bool gate;

  @override
  final bool handDrop;

  const _TestCustomMove({
    required this.from,
    required this.to,
    this.gate = false,
    this.handDrop = false,
  });
}

class _TestOtherCustomMove extends Move {
  @override
  final SquareIndex from;

  @override
  final SquareIndex to;

  const _TestOtherCustomMove({
    required this.from,
    required this.to,
  });
}

void main() {
  group('Move equality and hashCode', () {
    test('StandardMove value equality and hashCode', () {
      SquareIndex sq(int n) => SquareIndex(n);
      PieceKind pk(int n) => PieceKind(n);
      SquareContent sc(PieceKind kind) => SquareContent.make(kind, .black);
      CastlingDirection dir(CastlingDirection d) => d;

      final a = StandardMove(
        from: sq(12),
        to: sq(28),
        capturedPiece: sc(pk(1)),
        promoSource: pk(1),
        promoPiece: pk(4),
        castlingDir: dir(.kingside),
        castlingPieceSquare: sq(7),
        enPassant: true,
        setEnPassant: true,
      );
      final b = StandardMove(
        from: sq(12),
        to: sq(28),
        capturedPiece: sc(pk(1)),
        promoSource: pk(1),
        promoPiece: pk(4),
        castlingDir: dir(.kingside),
        castlingPieceSquare: sq(7),
        enPassant: true,
        setEnPassant: true,
      );

      expect(identical(a, b), false);
      expect(a, b);
      expect(a.hashCode, b.hashCode);

      expect(a, isNot(a.copyWith(from: sq(13))));
      expect(a, isNot(a.copyWith(to: sq(29))));
      expect(a, isNot(a.copyWith(capturedPiece: sc(pk(2)))));
      expect(a, isNot(a.copyWith(promoSource: pk(2))));
      expect(a, isNot(a.copyWith(promoPiece: pk(5))));
      expect(a, isNot(a.copyWith(castlingDir: dir(.queenside))));
      expect(a, isNot(a.copyWith(castlingPieceSquare: sq(0))));
      expect(a, isNot(a.copyWith(enPassant: false)));
      expect(a, isNot(a.copyWith(setEnPassant: false)));
    });

    test('StandardMove castling and promo fields distinguish moves', () {
      SquareIndex sq(int n) => SquareIndex(n);
      PieceKind pk(int n) => PieceKind(n);

      final kingside = StandardMove(
        from: sq(4),
        to: sq(6),
        castlingDir: .kingside,
        castlingPieceSquare: sq(7),
      );
      final queensideSameSquares = StandardMove(
        from: sq(4),
        to: sq(6),
        castlingDir: .queenside,
        castlingPieceSquare: sq(7),
      );
      final diffRookSquare = StandardMove(
        from: sq(4),
        to: sq(6),
        castlingDir: .kingside,
        castlingPieceSquare: sq(5),
      );

      expect(kingside, isNot(queensideSameSquares));
      expect(kingside, isNot(diffRookSquare));

      final promoFromPawn = StandardMove(
        from: sq(8),
        to: sq(0),
        promoSource: pk(1),
        promoPiece: pk(4),
      );
      final promoFromKnight = StandardMove(
        from: sq(8),
        to: sq(0),
        promoSource: pk(2),
        promoPiece: pk(4),
      );
      expect(promoFromPawn, isNot(promoFromKnight));
    });

    test('GatingMove distinguishes dropOnRookSquare, dropPiece, and child', () {
      SquareIndex sq(int n) => SquareIndex(n);
      PieceKind pk(int n) => PieceKind(n);

      final childA = StandardMove(
        from: sq(4),
        to: sq(6),
        castlingDir: .kingside,
        castlingPieceSquare: sq(7),
      );
      final childB = StandardMove(
        from: sq(4),
        to: sq(6),
        castlingDir: .kingside,
        castlingPieceSquare: sq(7),
      );

      final kingGate1 = GatingMove(
        child: childA,
        dropPiece: pk(5),
        dropOnRookSquare: false,
      );
      final kingGate2 = GatingMove(
        child: childB,
        dropPiece: pk(5),
        dropOnRookSquare: false,
      );
      final rookGate = GatingMove(
        child: childA,
        dropPiece: pk(5),
        dropOnRookSquare: true,
      );
      final diffPieceGate = GatingMove(
        child: childA,
        dropPiece: pk(6),
        dropOnRookSquare: false,
      );

      expect(identical(kingGate1, kingGate2), false);
      expect(kingGate1, kingGate2);
      expect(kingGate1.hashCode, kingGate2.hashCode);

      expect(kingGate1, isNot(rookGate));
      expect(rookGate, isNot(kingGate1));
      expect(kingGate1, isNot(diffPieceGate));
      expect(kingGate1, isNot(childA));
      expect(childA, isNot(kingGate1));

      final map = <Move, int>{kingGate1: 10, rookGate: 20};
      expect(map.length, 2);
      expect(map[kingGate2], 10);
      expect(map[rookGate], 20);
    });

    test('GatingMove in Seirawan castling generates distinct map keys', () {
      const fen =
          'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQK2R[HEhe] w '
          'KQkqABCDEFGHabcdefgh - 0 1';
      final g1 = Game(variant: CommonVariants.seirawan(), fen: fen);
      final g2 = Game(variant: CommonVariants.seirawan(), fen: fen);

      final mKing1 = g1.getMove('e1g1/ee1')!;
      final mRook1 = g1.getMove('e1g1/eh1')!;
      final mKing2 = g2.getMove('e1g1/ee1')!;
      final mRook2 = g2.getMove('e1g1/eh1')!;

      expect(mKing1, isNot(mRook1));
      expect(mKing1, mKing2);
      expect(mKing1.hashCode, mKing2.hashCode);
      expect(mRook1, mRook2);
      expect(mRook1.hashCode, mRook2.hashCode);

      final evals = <Move, int>{mKing1: 100, mRook1: 200};
      expect(evals.length, 2);
      expect(evals[mKing2], 100);
      expect(evals[mRook2], 200);
    });

    test('WrapperMove value equality and symmetry', () {
      SquareIndex sq(int n) => SquareIndex(n);
      PieceKind pk(int n) => PieceKind(n);

      final child1 = StandardMove(from: sq(1), to: sq(2));
      final child2 = StandardMove(from: sq(1), to: sq(2));
      final child3 = StandardMove(from: sq(1), to: sq(3));

      final w1 = WrapperMove(child: child1);
      final w2 = WrapperMove(child: child2);
      final w3 = WrapperMove(child: child3);
      final gate = GatingMove(child: child1, dropPiece: pk(2));

      expect(identical(w1, w2), false);
      expect(w1, w2);
      expect(w1.hashCode, w2.hashCode);
      expect(w1, isNot(w3));
      expect(w1, isNot(child1));
      expect(child1, isNot(w1));
      expect(w1, isNot(gate));
      expect(gate, isNot(w1));
    });

    test('DropMove value equality and hashCode', () {
      SquareIndex sq(int n) => SquareIndex(n);
      PieceKind pk(int n) => PieceKind(n);

      final d1 = DropMove(to: sq(20), piece: pk(3));
      final d2 = DropMove(to: sq(20), piece: pk(3));
      final dDiffSq = DropMove(to: sq(21), piece: pk(3));
      final dDiffPiece = DropMove(to: sq(20), piece: pk(4));
      final std = StandardMove(from: Bishop.hand, to: sq(20));

      expect(identical(d1, d2), false);
      expect(d1, d2);
      expect(d1.hashCode, d2.hashCode);
      expect(d1, isNot(dDiffSq));
      expect(d1, isNot(dDiffPiece));
      expect(d1, isNot(std));
      expect(std, isNot(d1));
    });

    test('PassMove and StaticMove value equality and type distinction', () {
      SquareIndex sq(int n) => SquareIndex(n);

      const p1 = PassMove();
      const p2 = PassMove();

      expect(p1, p2);
      expect(p1.hashCode, p2.hashCode);

      final s1 = StaticMove(sq(10));
      final s2 = StaticMove(sq(10));
      final s3 = StaticMove(sq(11));
      final sInvalid = const StaticMove(Bishop.invalid);
      final stdSame = StandardMove(from: sq(10), to: sq(10));

      expect(identical(s1, s2), false);
      expect(s1, s2);
      expect(s1.hashCode, s2.hashCode);
      expect(s1, isNot(s3));
      expect(s1, isNot(stdSame));
      expect(stdSame, isNot(s1));
      expect(p1, isNot(sInvalid));
      expect(sInvalid, isNot(p1));
    });

    test('MultiMove value equality compares full move sequence', () {
      SquareIndex sq(int n) => SquareIndex(n);

      final stepA1 = StandardMove(from: sq(0), to: sq(1));
      final stepA2 = StandardMove(from: sq(1), to: sq(2));
      final stepB1 = StandardMove(from: sq(0), to: sq(5));
      final stepB2 = StandardMove(from: sq(5), to: sq(2));
      final direct = StandardMove(from: sq(0), to: sq(2));

      final m1 = MultiMove(moves: [stepA1, stepA2]);
      final m2 = MultiMove(
        moves: [
          StandardMove(from: sq(0), to: sq(1)),
          StandardMove(from: sq(1), to: sq(2)),
        ],
      );
      final mSameEndpointsDiffPath = MultiMove(moves: [stepB1, stepB2]);
      final mSingleStep = MultiMove(moves: [direct]);
      List<Move> emptyMoves() => <Move>[];
      final mEmpty1 = MultiMove(moves: emptyMoves());
      final mEmpty2 = MultiMove(moves: emptyMoves());

      expect(identical(m1, m2), false);
      expect(m1, m2);
      expect(m1.hashCode, m2.hashCode);
      expect(m1, isNot(mSameEndpointsDiffPath));
      expect(m1, isNot(mSingleStep));
      expect(mEmpty1, mEmpty2);
      expect(mEmpty1.hashCode, mEmpty2.hashCode);
      expect(mEmpty1, isNot(m1));
    });

    test(
      'Base Move hashCode distinguishes gate and handDrop without cancellation',
      () {
        SquareIndex sq(int n) => SquareIndex(n);

        final plain = _TestCustomMove(from: sq(1), to: sq(2));
        final plainCopy = _TestCustomMove(from: sq(1), to: sq(2));
        final gated = _TestCustomMove(from: sq(1), to: sq(2), gate: true);
        final handDrop = _TestCustomMove(
          from: sq(1),
          to: sq(2),
          handDrop: true,
        );
        final otherType = _TestOtherCustomMove(from: sq(1), to: sq(2));

        expect(identical(plain, plainCopy), false);
        expect(plain, plainCopy);
        expect(plain.hashCode, plainCopy.hashCode);

        expect(plain, isNot(gated));
        expect(plain.hashCode, isNot(gated.hashCode));
        expect(plain, isNot(handDrop));
        expect(plain.hashCode, isNot(handDrop.hashCode));
        expect(plain, isNot(otherType));
        expect(otherType, isNot(plain));
      },
    );
  });
}
