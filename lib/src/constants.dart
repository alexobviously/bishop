import 'package:bishop/bishop.dart';

extension type const Colour(int value) implements int {
  static const Colour white = Colour(0);
  static const Colour black = Colour(1);
  static const Colour neutralHostile = Colour(2);
  static const Colour neutralPassive = Colour(3);
  static const List<Colour> colours = [white, black];
  Colour get opponent => Colour(1 - value);
  bool get isWhite => value == white.value;
  bool get isBlack => value == black.value;
  bool get isNeutral => value >= neutralHostile.value;
}

typedef Hand = List<PieceKind>;

// TODO: there's a lot of stuff here now, maybe refactor and not call this constants?
class Bishop {
  static const version = '2.0.1';

  static const Colour white = .white;
  static const Colour black = .black;
  static const List<Colour> colours = [white, black];
  static const Colour neutralHostile = .neutralHostile;
  static const Colour neutralPassive = .neutralPassive;

  static const SquareIndex boardStart = .boardStart;
  static const SquareIndex invalid = .invalid;
  static const SquareIndex hand = .hand;
  static const SquareContent empty = .empty;
  static const defaultSeed = 7363661891;

  static const List<int> playerDirection = [-1, 1, -1, -1];
  static const List<String> playerName = [
    'White',
    'Black',
    'Neutral',
    'Neutral',
  ];
  // temporary, this will be controllable/generative eventually
  static const numPlayers = 4;

  static const int asciiA = 97;
  static const int mateLower = 90000;
  static const int mateUpper = 100000;

  /// The value assigned to pieces that aren't explicitly valuated.
  static const int defaultPieceValue = 200;

  /// Pieces in hand are slightly more valuable.
  static const int handBonusValue = 25;

  /// The bit that represents whether a piece is in its custom state.
  static const int initialStateBit = 18;

  /// The bit at which custom flags/state encoding starts in piece ints.
  static const int flagsStartBit = 19;

  // Just shorthands for building variants
  static const int fileA = 0;
  static const int fileB = 1;
  static const int fileC = 2;
  static const int fileD = 3;
  static const int fileE = 4;
  static const int fileF = 5;
  static const int fileG = 6;
  static const int fileH = 7;
  static const int fileI = 8;
  static const int fileJ = 9;
  static const int fileK = 10;
  static const int fileL = 11;
  static const int fileM = 12;
  static const int fileN = 13;
  static const int fileO = 14;
  static const int fileP = 15;

  static const int rank1 = 0;
  static const int rank2 = 1;
  static const int rank3 = 2;
  static const int rank4 = 3;
  static const int rank5 = 4;
  static const int rank6 = 5;
  static const int rank7 = 6;
  static const int rank8 = 7;
  static const int rank9 = 8;
  static const int rank10 = 9;
  static const int rank11 = 10;
  static const int rank12 = 11;
  static const int rank13 = 12;
  static const int rank14 = 13;
  static const int rank15 = 14;
  static const int rank16 = 15;

  static const Map<String, String> unicodePieces = {
    'R': '♜',
    'N': '♞',
    'B': '♝',
    'Q': '♛',
    'K': '♚',
    'P': '♟',
    'r': '♖',
    'n': '♘',
    'b': '♗',
    'q': '♕',
    'k': '♔',
    'p': '♙',
    '.': '·',
  };

  /// Gets the file for [square], according to [size].
  static int file(SquareIndex square, [BoardSize size = BoardSize.standard]) =>
      size.file(square);

  /// Gets the rank for [square], according to [size].
  static int rank(SquareIndex square, [BoardSize size = BoardSize.standard]) =>
      size.rank(square);

  /// Returns the square index at [file] and [rank], according to [size].
  static SquareIndex square(
    int file,
    int rank, [
    BoardSize size = BoardSize.standard,
  ]) => size.square(file, rank);

  /// Determines whether a square is on the board.
  static bool onBoard(
    SquareIndex square, [
    BoardSize size = const BoardSize(8, 8),
  ]) => size.onBoard(square);

  /// Returns the name for a square, according to chess conventions, e.g. c6, b1.
  static String squareName(
    SquareIndex square, [
    BoardSize size = const BoardSize(8, 8),
  ]) => size.squareName(square);

  /// Returns the square id for a square with [name].
  static SquareIndex squareNumber(
    String name, [
    BoardSize size = const BoardSize(8, 8),
  ]) => size.squareNumber(name);

  static Map<String, PieceType> get chessPieces => {
    'P': PieceType.pawn(),
    'N': PieceType.knight(),
    'B': PieceType.bishop(),
    'R': PieceType.rook(),
    'Q': PieceType.queen(),
    'K': PieceType.king(),
  };
}

/// Defines whether a move definition allows captures, quiet moves or both.
enum Modality {
  quiet('m'),
  capture('c'),
  both('');

  final String betza;
  Modality(this.betza);
  factory fromBetza(String betza) => values.firstWhere((e) => e.betza == betza);
}

/// Defines different types of gating for variants.
///
/// [flex] is like gating in Seirawan chess: any piece in the gate can be gated
/// on any square.
///
/// [fixed] is like gating in Musketeer chess: pieces are fixed in a position
/// in the gate, and only when the piece on the corresponding square is moved
/// can a piece be gated.
enum GatingMode {
  none,
  flex,
  fixed;

  bool operator >(GatingMode other) => index > other.index;
  bool operator <(GatingMode other) => index < other.index;
  bool operator >=(GatingMode other) => index >= other.index;
  bool operator <=(GatingMode other) => index <= other.index;
}

/// All built in variants.
enum Variants {
  chess(Variant.standard),
  chess960(CommonVariants.chess960),
  crazyhouse(CommonVariants.crazyhouse),
  capablanca(LargeVariants.capablanca),
  grand(LargeVariants.grand),
  opulent(LargeVariants.opulent),
  shako(LargeVariants.shako),
  tenCubed(LargeVariants.tenCubed),
  mini(SmallVariants.mini),
  miniRandom(SmallVariants.miniRandom),
  micro(SmallVariants.micro),
  nano(SmallVariants.nano),
  dragonfly(SmallVariants.dragonfly),
  seirawan(CommonVariants.seirawan),
  threeCheck(CommonVariants.threeCheck),
  koth(CommonVariants.kingOfTheHill),
  atomic(CommonVariants.atomic),
  horde(CommonVariants.horde),
  racingKings(CommonVariants.racingKings),
  antichess(CommonVariants.antichess),
  shatranj(CommonVariants.shatranj),
  makruk(CommonVariants.makruk),
  musketeer(Musketeer.variant),
  xiangqi(Xiangqi.xiangqi),
  miniXiangqi(Xiangqi.mini),
  manchu(Xiangqi.manchu),
  shogi(Shogi.shogi),
  dobutsu(Dobutsu.dobutsu, alt: 'Dobutsu Shogi'),
  spawn(MiscVariants.spawn, alt: 'Spawn Chess'),
  kinglet(MiscVariants.kinglet, alt: 'Kinglet Chess'),
  extinction(MiscVariants.extinction),
  threeKings(MiscVariants.threeKings, alt: 'Three Kings Chess'),
  domination(MiscVariants.domination),
  dart(MiscVariants.dart),
  andernach(MiscVariants.andernach),
  jesonMor(OtherGames.jesonMor),
  legan(MiscVariants.legan),
  clobber(OtherGames.clobber),
  clobber10(OtherGames.clobber10),
  kono(OtherGames.kono, alt: 'Five Field Kono'),
  joust(OtherGames.joust),
  knightmate(MiscVariants.knightmate),
  breakthrough(OtherGames.breakthrough),
  pocketKnight(MiscVariants.pocketKnight),
  hoppelPoppel(FairyVariants.hoppelPoppel),
  newZealand(FairyVariants.newZealand, alt: 'New Zealand Chess'),
  grasshopper(FairyVariants.grasshopper, alt: 'Grasshopper Chess'),
  nightrider(FairyVariants.nightrider, alt: 'Nightrider Chess'),
  berolina(FairyVariants.berolina, alt: 'Berolina Chess'),
  wolf(FairyVariants.wolf, alt: 'Wolf Chess'),
  troitzky(ShapeVariants.troitzky, alt: 'Troitzky Chess'),
  omega(ShapeVariants.omega, alt: 'Omega Chess'),
  orda(Orda.orda),
  ordaMirror(Orda.ordaMirror);

  final Variant Function() builder;
  final String? alt;
  Variants(this.builder, {this.alt});

  String get _nameSimple => name.toLowerCase().replaceAll(' ', '');
  String? get _altSimple => alt?.toLowerCase().replaceAll(' ', '');

  bool matchName(String n) => [
    _nameSimple,
    if (alt != null) _altSimple,
  ].contains(n.toLowerCase().replaceAll(' ', ''));

  bool matchNamePartial(String n) =>
      _nameSimple.startsWith(n) || (_altSimple?.startsWith(n) ?? false);

  bool matchNamePartialInverse(String n) {
    n = n.toLowerCase().replaceAll(' ', '');
    return n.startsWith(_nameSimple) ||
        (alt != null && n.startsWith(_altSimple!));
  }

  static Variants? match(String name, {bool allowIncomplete = true}) {
    final v = values.where((e) => e.matchName(name)).firstOrNull;
    if (v != null || !allowIncomplete) return v;
    return values.where((e) => e.matchNamePartial(name)).firstOrNull ??
        values.where((e) => e.matchNamePartialInverse(name)).firstOrNull;
  }

  /// Builds a `Variant` for use with `Game`.
  Variant build() => builder();
}

class BishopException {
  final String? message;
  const BishopException([this.message]);

  @override
  String toString() =>
      message == null ? 'BishopException' : 'BishopException($message)';
}

typedef MoveChecker = bool Function(MoveParams params);
typedef PieceMoveChecker = bool Function(PieceMoveParams params);

class MoveParams {
  final Colour colour;
  final BishopState state;
  final BuiltVariant variant;

  BoardSize get size => variant.boardSize;

  const MoveParams({
    required this.colour,
    required this.state,
    required this.variant,
  });
}

class PieceMoveParams extends MoveParams {
  final SquareIndex from;
  final MoveDefinition moveDefinition;

  SquareContent get piece => state.board[from];

  const PieceMoveParams({
    required super.colour,
    required super.state,
    required super.variant,
    required this.from,
    required this.moveDefinition,
  });
}

/// Defines forced capture behaviour.
/// Currently only [any] is supported, meaning that any capture move is allowed
/// if there are capture moves, but no non-capturing (quiet) moves.
enum ForcedCapture {
  any;

  // todo: support 'most pieces' option like draughts, and highest value

  ForcedCapture();
  static ForcedCapture fromName(String name) =>
      values.firstWhere((e) => e.name == name);
}
