part of 'game.dart';

abstract class GameResult {
  const GameResult();

  /// A human-readable string describing the result.
  String get readable;

  /// 'Soft' results will not delegalise moves.
  /// This is useful for cases like points-based wins, where if the opponent
  /// is going to win next move no matter what, the current player should still
  /// be able to make a move.
  bool get soft => false;

  @override
  String toString() => 'GameResult';

  String get scoreString => '1/2-1/2';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GameResult && other.runtimeType == runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// A special case to propagate invalidation through to makeMove.
class InvalidMoveResult extends GameResult {
  const InvalidMoveResult();

  @override
  String toString() => 'InvalidMoveResult';

  @override
  String get readable => 'Invalid Move';
}

class WonGame extends GameResult {
  final Colour winner;
  const WonGame({required this.winner});

  @override
  String toString() => 'WonGame($winner)';

  @override
  String get readable => '${Bishop.playerName[winner]} won';

  @override
  String get scoreString => winner == .white ? '1-0' : '0-1';

  @override
  bool operator ==(Object other) =>
      super == other && other is WonGame && winner == other.winner;

  @override
  int get hashCode => Object.hash(super.hashCode, winner);
}

class DrawnGame extends GameResult {
  const DrawnGame();

  @override
  String toString() => 'DrawnGame';

  @override
  String get readable => 'Drawn';

  @override
  String get scoreString => '1/2-1/2';
}

class WonGameCheckmate extends WonGame {
  const WonGameCheckmate({required super.winner});

  @override
  String toString() => 'WonGameCheckmate($winner)';

  @override
  String get readable => '${super.readable} by checkmate';
}

class WonGameCheckLimit extends WonGame {
  final int numChecks;
  const WonGameCheckLimit({required super.winner, required this.numChecks});

  @override
  String toString() => 'WonGameCheckLimit($winner, $numChecks)';

  @override
  String get readable => '${super.readable} by checking $numChecks times';

  @override
  bool operator ==(Object other) =>
      super == other &&
      other is WonGameCheckLimit &&
      numChecks == other.numChecks;

  @override
  int get hashCode => Object.hash(super.hashCode, numChecks);
}

class WonGameEnteredRegion extends WonGame {
  final SquareIndex square;
  const WonGameEnteredRegion({required super.winner, required this.square});

  @override
  String toString() => 'WonGameEnteredRegion($winner, $square)';

  @override
  String get readable => '${super.readable} by entering region';

  @override
  bool operator ==(Object other) =>
      super == other && other is WonGameEnteredRegion && square == other.square;

  @override
  int get hashCode => Object.hash(super.hashCode, square);
}

class WonGameExitedRegion extends WonGame {
  final SquareIndex square;
  const WonGameExitedRegion({required super.winner, required this.square});

  @override
  String toString() => 'WonGameExitedRegion($winner, $square)';

  @override
  String get readable => '${super.readable} by exiting region';

  @override
  bool operator ==(Object other) =>
      super == other && other is WonGameExitedRegion && square == other.square;

  @override
  int get hashCode => Object.hash(super.hashCode, square);
}

class WonGameRoyalDead extends WonGame {
  const WonGameRoyalDead({required super.winner});

  @override
  String toString() => 'WonGameRoyalDead($winner)';
}

class WonGameElimination extends WonGame {
  final String? pieceType;
  const WonGameElimination({required super.winner, this.pieceType});

  @override
  String toString() => 'WonGameElimination($winner)';

  @override
  String get readable => [
    super.readable,
    'by elimination',
    if (pieceType != null) '($pieceType)',
  ].join(' ');

  @override
  bool operator ==(Object other) =>
      super == other &&
      other is WonGameElimination &&
      pieceType == other.pieceType;

  @override
  int get hashCode => Object.hash(super.hashCode, pieceType);
}

class WonGameStalemate extends WonGame {
  const WonGameStalemate({required super.winner});

  @override
  String toString() => 'WonGameStalemate($winner)';

  @override
  String get readable => '${super.readable} by stalemate';
}

class WonGamePoints extends WonGame {
  final int points;
  const WonGamePoints({required super.winner, required this.points});

  @override
  String toString() => 'WonGamePoints($winner, $points)';

  @override
  String get readable => '${super.readable} on points: $points';

  @override
  bool get soft => true;

  @override
  bool operator ==(Object other) =>
      super == other && other is WonGamePoints && points == other.points;

  @override
  int get hashCode => Object.hash(super.hashCode, points);
}

class DrawnGameStalemate extends DrawnGame {
  const DrawnGameStalemate();

  @override
  String toString() => 'DrawnGameStalemate';

  @override
  String get readable => '${super.readable} by stalemate';
}

class DrawnGameInsufficientMaterial extends DrawnGame {
  const DrawnGameInsufficientMaterial();

  @override
  String toString() => 'DrawnGameInsufficientMaterial';

  @override
  String get readable => '${super.readable} by insufficient material';
}

class DrawnGameRepetition extends DrawnGame {
  final int repeats;
  const DrawnGameRepetition({required this.repeats});

  @override
  String toString() => 'DrawnGameRepetition($repeats)';

  @override
  String get readable => '${super.readable} by repetition';

  @override
  bool operator ==(Object other) =>
      super == other &&
      other is DrawnGameRepetition &&
      repeats == other.repeats;

  @override
  int get hashCode => Object.hash(super.hashCode, repeats);
}

class DrawnGameLength extends DrawnGame {
  final int halfMoves;
  const DrawnGameLength({required this.halfMoves});

  @override
  String toString() => 'DrawnGameLength($halfMoves)';

  @override
  String get readable => '${super.readable} by half move rule';

  @override
  bool operator ==(Object other) =>
      super == other &&
      other is DrawnGameLength &&
      halfMoves == other.halfMoves;

  @override
  int get hashCode => Object.hash(super.hashCode, halfMoves);
}

class DrawnGameBothRoyalsDead extends DrawnGame {
  const DrawnGameBothRoyalsDead();

  @override
  String toString() => 'DrawnGameBothRoyalsDead';

  @override
  String get readable => '${super.readable} by mutual destruction';
}

class DrawnGameElimination extends DrawnGame {
  const DrawnGameElimination();

  @override
  String toString() => 'DrawnGameElimination';

  @override
  String get readable => '${super.readable} by elimination';
}

class DrawnGamePoints extends DrawnGame {
  final int points;
  const DrawnGamePoints(this.points);

  @override
  String toString() => 'DrawnGamePoints($points)';

  @override
  String get readable => '${super.readable} on points: $points';

  @override
  bool operator ==(Object other) =>
      super == other && other is DrawnGamePoints && points == other.points;

  @override
  int get hashCode => Object.hash(super.hashCode, points);
}

class DrawnGameEnteredRegion extends DrawnGame {
  final Colour player;
  final SquareIndex square;
  const DrawnGameEnteredRegion({required this.player, required this.square});

  @override
  String toString() => 'DrawnGameEnteredRegion($square)';

  @override
  String get readable =>
      '${super.readable} by ${Bishop.playerName[player]} entering region';

  @override
  bool operator ==(Object other) =>
      super == other &&
      other is DrawnGameEnteredRegion &&
      player == other.player &&
      square == other.square;

  @override
  int get hashCode => Object.hash(super.hashCode, player, square);
}

class DrawnGameExitedRegion extends DrawnGame {
  final Colour player;
  final SquareIndex square;
  const DrawnGameExitedRegion({required this.player, required this.square});

  @override
  String toString() => 'DrawnGameExitedRegion($square)';

  @override
  String get readable =>
      '${super.readable} by ${Bishop.playerName[player]} exiting region';

  @override
  bool operator ==(Object other) =>
      super == other &&
      other is DrawnGameExitedRegion &&
      player == other.player &&
      square == other.square;

  @override
  int get hashCode => Object.hash(super.hashCode, player, square);
}
