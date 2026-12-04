import 'dart:math';

import 'package:bishop/bishop.dart';

// todo: try to make this a bit more stateless somehow?

/// Used for hashing and storing board states.
/// https://en.wikipedia.org/wiki/Zobrist_hashing
class Zobrist {
  final int seed;
  static const int meta = 0;

  /// Number of auxiliary rows reserved at the end of `dimX` for non-square
  /// state such as castling rights and side to move.
  static const int numAux = 16;

  late List<List<int>> table;
  Map<int, int> hashes = {};

  int? _dimX;
  int? _dimY;
  int? _castling;
  int? _turn;

  int get dimX {
    _dimX ??= table.length;
    return _dimX!;
  }

  int get dimY {
    _dimY ??= table.first.length;
    return _dimY!;
  }

  /// Row index in [table] for castling rights, placed in the reserved auxiliary
  /// rows at the end of `dimX`.
  int get castling {
    _castling ??= dimX - 2;
    return _castling!;
  }

  /// Row index in [table] for side to move, placed in the reserved auxiliary
  /// rows at the end of `dimX`.
  int get turn {
    _turn ??= dimX - 1;
    return _turn!;
  }

  Zobrist(BuiltVariant variant, this.seed, {List<List<int>>? table}) {
    this.table = table ?? buildTable(variant, seed);
  }

  /// Builds a Zobrist lookup table given [variant] and [seed].
  static List<List<int>> buildTable(BuiltVariant variant, int seed) {
    const int numParts = 4;
    Random r = Random(seed);
    int dimX = variant.boardSize.numIndices + numAux;
    int dimY = max(variant.pieces.length * 4, CastlingRights.mask.value + 1);
    List<List<int>> table = List<List<int>>.generate(
      dimX,
      (i) => List<int>.generate(dimY, (j) => 0),
    );
    for (int i = 0; i < dimX; i++) {
      for (int j = 0; j < dimY; j++) {
        int value = 0;
        for (int k = 0; k < numParts; k++) {
          // compute a random 64 bit int
          int part = r.nextInt(1 << 16); // 16 bit because max value is 2^32-1
          value <<= 16;
          value += part;
        }
        table[i][j] = value;
      }
    }
    return table;
  }

  /// Computes the hash of [state].
  int compute(BishopState state) {
    Board board = state.board;
    int hash = 0;
    for (int i = 0; i < board.length; i++) {
      final sq = SquareIndex(i);
      if (board[sq].isNotEmpty) hash ^= table[i][board[sq].piece.value];
    }
    if (state.epSquare != null) hash ^= table[state.epSquare!.value][meta];
    hash ^= table[castling][state.castlingRights.value];
    if (state.turn == .black) hash ^= table[turn][meta];
    // todo: hands and gates

    return hash;
  }

  /// Increments the count for [hash].
  int incrementHash(int hash) {
    if (hashes.containsKey(hash)) {
      hashes[hash] = hashes[hash]! + 1;
    } else {
      hashes[hash] = 1;
    }
    return hashes[hash]!;
  }

  /// Decrements the count for [hash].
  int decrementHash(int hash) {
    if (hashes.containsKey(hash)) {
      hashes[hash] = hashes[hash]! - 1;
      int hits = hashes[hash]!;
      if (hashes[hash]! < 1) {
        hashes.remove(hash);
        hits = 0;
      }
      return hits;
    } else {
      return 0;
    }
  }

  /// Returns the number of hits for [hash].
  int hashHits(int hash) => hashes[hash] ?? 0;
}
