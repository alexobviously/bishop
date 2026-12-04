import 'package:bishop/bishop.dart';
import 'package:test/test.dart';

void main() {
  group('Square/Piece Representation', () {
    test('Empty', () {
      const x = SquareContent.empty;
      expect(x.isEmpty, true);
      expect(x.piece, Piece.none);
      expect(x.hasFlag(4), false);
      expect(x.inInitialState, false);
    });
    test('Simple Piece', () {
      final x = SquareContent.make(const PieceKind(3), .white);
      expect(x.isEmpty, false);
      expect(x.kind, const PieceKind(3));
      expect(x.colour, Colour.white);
      expect(x.flags, 0);
      expect(x.inInitialState, false);
    });
    test('Promoted Piece', () {
      final x = SquareContent.make(
        const PieceKind(2),
        .black,
        internalType: const PieceKind(1),
      );
      expect(x.isEmpty, false);
      expect(x.kind, const PieceKind(2));
      expect(x.internalType, const PieceKind(1));
      expect(x.colour, Colour.black);
      expect(x.flags, 0);
      expect(x.piece, Piece.from(const PieceKind(2), .black));
      expect(x.inInitialState, false);
    });
    test('Piece with Flags', () {
      final x = SquareContent.make(
        const PieceKind(6),
        .black,
      ).setFlag(3).setFlag(7);
      expect(x.isEmpty, false);
      expect(x.kind, const PieceKind(6));
      expect(x.hasFlag(3), true);
      expect(x.hasFlag(4), false);
      expect(x.hasFlag(7), true);
      expect(x.inInitialState, false);
    });
    test('Piece in Initial State', () {
      final x = SquareContent.make(
        const PieceKind(1),
        .white,
        initialState: true,
      );
      expect(x.isEmpty, false);
      expect(x.kind, const PieceKind(1));
      expect(x.inInitialState, true);
    });
    test('Compare SquareContent.make to alterations', () {
      final x = SquareContent.make(const PieceKind(7), .white)
          .flipColour()
          .setFlag(7)
          .toggleFlag(8)
          .toggleFlag(4)
          .unsetFlag(8)
          .setInitialState(true)
          .setInternalType(const PieceKind(4));
      final y = SquareContent.make(
        const PieceKind(7),
        .black,
        flags: makeFlags([4, 7]),
        internalType: const PieceKind(4),
        initialState: true,
      );
      expect(x, y);
    });
  });
  test('Remove Flags', () {
    final x = SquareContent.make(
      const PieceKind(1),
      .white,
    ).setFlag(3).setFlag(7);
    expect(x.hasFlag(3), true);
    expect(x.removeFlags().flags, 0);
  });

  group('SquareIndex and Board', () {
    test('SquareIndex sentinels, operators, and comparisons', () {
      expect(SquareIndex.invalid.isInvalid, isTrue);
      expect(SquareIndex.invalid.isValid, isFalse);
      expect(SquareIndex.hand.isHand, isTrue);
      expect(SquareIndex.boardStart.isOnBoardRange, isTrue);
      expect(SquareIndex.hand.isOnBoardRange, isFalse);

      const a = SquareIndex(16);
      const b = SquareIndex(32);
      expect(a + 16, b);
      expect(b - 16, a);
      expect(a.deltaTo(b), 16);
      expect(b.deltaTo(a), -16);
      expect(a < b, isTrue);
      expect(b > a, isTrue);
      expect(a <= a, isTrue);
      expect(a >= a, isTrue);
    });

    test('Board indexing, copy, and map', () {
      final board = Board.filled(4);
      final piece = SquareContent.make(const PieceKind(1), .white);
      board[const SquareIndex(2)] = piece;
      expect(board.length, 4);
      expect(board[const SquareIndex(2)], piece);
      expect(board[const SquareIndex(0)], SquareContent.empty);

      final copied = board.copy();
      copied[const SquareIndex(2)] = SquareContent.empty;
      expect(board[const SquareIndex(2)], piece);
      expect(copied[const SquareIndex(2)], SquareContent.empty);

      final flipped = board.map((c) => c.isEmpty ? c : c.flipColour());
      expect(flipped[const SquareIndex(2)].colour, Colour.black);
    });

    test('BoardSize.denseIndex and fromDenseIndex round-trip', () {
      for (final size in const [
        BoardSize.standard,
        BoardSize.mini,
        BoardSize.xiangqi,
        BoardSize(10, 8),
      ]) {
        for (int dense = 0; dense < size.numSquares; dense++) {
          final sq = size.fromDenseIndex(dense);
          expect(size.onBoard(sq), isTrue);
          expect(size.denseIndex(sq), dense);
        }
        expect(size.denseIndex(size.square(0, size.maxRank)), 0);
        expect(
          size.denseIndex(size.square(size.maxFile, 0)),
          size.numSquares - 1,
        );
      }
    });
  });
}
