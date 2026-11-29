import 'constants.dart';

// Square anatomy
// [00-01]    2 bit:    colour    (0: white, 1: black)
// [02-09]    8 bits:   piece type
// [10-17]    8 bits:   internal piece type
// [18]       1 bit:    initial state flag
// [19-31]    13 bits:  flags     in reality probably 45 bits

extension type const SquareContent(int value) {
  static const empty = SquareContent(0);
  static const invalid = SquareContent(-1);

  factory make(
    PieceKind kind,
    Colour colour, {
    PieceKind internalType = PieceKind.none,
    bool initialState = false,
    int flags = 0,
  }) => SquareContent(
    (flags << Bishop.flagsStartBit) |
        (initialState ? (1 << Bishop.initialStateBit) : 0) |
        (internalType.value << 10) |
        (kind.value << 2) |
        colour.value,
  );

  factory piece(
    Piece piece, {
    PieceKind internalType = PieceKind.none,
    bool initialState = false,
    int flags = 0,
  }) => SquareContent(
    (flags << Bishop.flagsStartBit) |
        (initialState ? (1 << Bishop.initialStateBit) : 0) |
        (internalType.value << 10) |
        piece.value,
  );

  /// Creates a [SquareContent] storing a custom state value in the flag bits.
  factory customState(int value) =>
      SquareContent(value << Bishop.flagsStartBit);

  /// Strips all flags and internal types, giving you only the 10-bit [Piece].
  Piece get piece => Piece(value & 1023);
  Colour get colour => piece.colour;
  PieceKind get kind => piece.kind;

  PieceKind get internalType => PieceKind((value >> 10) & 255);
  bool get hasInternalType => internalType.isSomething;
  int get flags => value >> Bishop.flagsStartBit;
  bool get inInitialState => hasBit(Bishop.initialStateBit);
  bool get isEmpty => kind.isNone;
  bool get isNotEmpty => kind.isSomething;

  SquareContent setBit(int bit) => SquareContent(value | (1 << bit));
  SquareContent unsetBit(int bit) => SquareContent(value & ~(1 << bit));
  SquareContent toggleBit(int bit) => SquareContent(value ^ (1 << bit));
  bool hasBit(int bit) => (value & (1 << bit)) != 0;
  SquareContent setFlag(int flag) => setBit(Bishop.flagsStartBit + flag);
  SquareContent unsetFlag(int flag) => unsetBit(Bishop.flagsStartBit + flag);
  SquareContent toggleFlag(int flag) => toggleBit(Bishop.flagsStartBit + flag);
  bool hasFlag(int flag) => hasBit(Bishop.flagsStartBit + flag);
  SquareContent removeFlags() =>
      SquareContent(value & ((1 << Bishop.flagsStartBit) - 1));
  SquareContent setInternalType(PieceKind type) => SquareContent.make(
    kind,
    colour,
    internalType: type,
    initialState: inInitialState,
    flags: flags,
  );
  SquareContent setInitialState(bool initial) => initial
      ? setBit(Bishop.initialStateBit)
      : unsetBit(Bishop.initialStateBit);
  SquareContent flipColour() => SquareContent(value ^ 1);
}

extension type const PieceKind(int value) {
  static const none = PieceKind(0);
  static const invalid = PieceKind(-1);

  bool get isNone => value == 0;
  bool get isSomething => value != 0;
}

/// [00-01]   2 bit:    colour    (0: white, 1: black)
/// [02-09]   8 bits:   piece type
extension type const Piece(int value) {
  static const none = Piece(0);
  static const invalid = Piece(-1);

  factory from(PieceKind kind, Colour colour) =>
      Piece((kind.value << 2) | colour.value);
  Colour get colour => Colour(value & 3);
  PieceKind get kind => PieceKind((value >> 2) & 255);
  bool get isNone => value == 0;
  bool get isSomething => value != 0;
  Piece flipColour() => Piece(value ^ 1);
}

int makeFlags(List<int> flags) => flags.fold<int>(0, (p, e) => p + (1 << e));

String fileSymbol(int file) => String.fromCharCode(Bishop.asciiA + file);
int fileFromSymbol(String symbol) =>
    symbol.toLowerCase().codeUnits[0] - Bishop.asciiA;
