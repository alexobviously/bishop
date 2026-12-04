part of 'game.dart';

extension GameUtils on Game {
  /// Performs a [divide perft test](https://www.chessprogramming.org/Perft#Divide), to [depth].
  Map<String, int> divide(int depth) {
    List<Move> moves = generateLegalMoves();
    Map<String, int> perfts = {};
    for (Move m in moves) {
      if (!makeMove(m, false)) continue;
      perfts[toAlgebraic(m)] = perft(depth - 1);
      undo();
    }
    return perfts;
  }

  /// Returns a naive material evaluation of the current position, from the perspective of [player].
  /// Return value is in [centipawns](https://www.chessprogramming.org/Centipawns).
  /// For example, if white has captured a rook from black with no compensation, this will return +500.
  int evaluate(Colour player) {
    int eval = 0;
    final pieces = state.pieces;
    final pieceDefs = variant.pieces;
    final opponent = player.opponent;
    for (int i = 1; i < pieceDefs.length; i++) {
      final base = i << 2;
      final count =
          pieces[base + player.value] -
          pieces[base + opponent.value] -
          pieces[base + Bishop.neutralHostile.value] -
          pieces[base + Bishop.neutralPassive.value];
      if (count != 0) {
        eval += count * pieceDefs[i].value;
      }
    }
    if (variant.handsEnabled && state.hands != null) {
      eval +=
          (state.hands![player].length - state.hands![opponent].length) *
          Bishop.handBonusValue;
    }
    if (variant.gating && state.gates != null) {
      for (final p in state.gates![player]) {
        eval -= pieceDefs[p.value].value;
      }
      for (final p in state.gates![opponent]) {
        eval += pieceDefs[p.value].value;
      }
    }
    return eval;
  }
}
