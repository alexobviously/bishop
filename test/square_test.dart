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
}
