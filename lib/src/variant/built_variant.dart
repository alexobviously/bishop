part of 'variant.dart';

class const BuiltVariant({
  required final Variant data,
  required final List<PieceDefinition> pieces,
  required final Map<String, PieceDefinition> pieceLookup,
  required final Map<String, PieceKind> pieceIndexLookup,
  required final List<PieceKind> promotionPieces,
  required final List<PieceKind> promotablePieces,
  final Map<PieceKind, int>? promoLimits,
  final Map<PieceKind, List<PieceKind>>? promoMap,
  final PromotionBuilder? promotionBuilder,
  final DropBuilderFunction? dropBuilder,
  final Set<PieceKind> excludedHandPieces = const {},
  final MoveChecker? passChecker,
  final PieceMoveChecker? firstMoveChecker,
  required final PieceKind epPiece,
  required final PieceKind castlingPiece,
  required final PieceKind rookPiece,
  required final PieceKind royalPiece,
  required final MaterialConditions<PieceKind> materialConditions,
  required final Map<String, BuiltRegion> regions,
  required final Map<Piece, List<String>> winRegions,
  required final List<Action> actions,
  required final Map<ActionEvent, List<Action>> actionsByEvent,
  final StateTransformFunction? stateTransformer,
  final List<MoveGenFunction> moveGenerators = const [],
  final Map<Type, MoveProcessorFunction> moveProcessors = const {},
  final Map<Type, MoveFormatterFunction> algebraicMoveFormatters = const {},
  final Map<Type, MoveFormatterFunction> prettyMoveFormatters = const {},
}) {
  BuiltVariant copyWith({
    Variant? data,
    List<PieceDefinition>? pieces,
    Map<String, PieceDefinition>? pieceLookup,
    Map<String, PieceKind>? pieceIndexLookup,
    List<PieceKind>? promotionPieces,
    List<PieceKind>? promotablePieces,
    Map<PieceKind, int>? promoLimits,
    Map<PieceKind, List<PieceKind>>? promoMap,
    PromotionBuilder? promotionBuilder,
    DropBuilderFunction? dropBuilder,
    Set<PieceKind>? excludedHandPieces,
    MoveChecker? passChecker,
    PieceMoveChecker? firstMoveChecker,
    PieceKind? royalPiece,
    PieceKind? epPiece,
    PieceKind? castlingPiece,
    PieceKind? rookPiece,
    MaterialConditions<PieceKind>? materialConditions,
    Map<String, BuiltRegion>? regions,
    Map<Piece, List<String>>? winRegions,
    List<Action>? actions,
    Map<ActionEvent, List<Action>>? actionsByEvent,
    StateTransformFunction? stateTransformer,
    List<MoveGenFunction>? moveGenerators,
    Map<Type, MoveProcessorFunction>? moveProcessors,
    Map<Type, MoveFormatterFunction>? algebraicMoveFormatters,
    Map<Type, MoveFormatterFunction>? prettyMoveFormatters,
  }) => BuiltVariant(
    data: data ?? this.data,
    pieces: pieces ?? this.pieces,
    pieceLookup: pieceLookup ?? this.pieceLookup,
    pieceIndexLookup: pieceIndexLookup ?? this.pieceIndexLookup,
    promotionPieces: promotionPieces ?? this.promotionPieces,
    promotablePieces: promotablePieces ?? this.promotablePieces,
    promoLimits: promoLimits ?? this.promoLimits,
    promoMap: promoMap ?? this.promoMap,
    promotionBuilder: promotionBuilder ?? this.promotionBuilder,
    dropBuilder: dropBuilder ?? this.dropBuilder,
    excludedHandPieces: excludedHandPieces ?? this.excludedHandPieces,
    passChecker: passChecker ?? this.passChecker,
    firstMoveChecker: firstMoveChecker ?? this.firstMoveChecker,
    royalPiece: royalPiece ?? this.royalPiece,
    epPiece: epPiece ?? this.epPiece,
    castlingPiece: castlingPiece ?? this.castlingPiece,
    rookPiece: rookPiece ?? this.rookPiece,
    materialConditions: materialConditions ?? this.materialConditions,
    regions: regions ?? this.regions,
    winRegions: winRegions ?? this.winRegions,
    actions: actions ?? this.actions,
    actionsByEvent: actionsByEvent ?? this.actionsByEvent,
    stateTransformer: stateTransformer ?? this.stateTransformer,
    moveGenerators: moveGenerators ?? this.moveGenerators,
    moveProcessors: moveProcessors ?? this.moveProcessors,
    algebraicMoveFormatters:
        algebraicMoveFormatters ?? this.algebraicMoveFormatters,
    prettyMoveFormatters: prettyMoveFormatters ?? this.prettyMoveFormatters,
  );

  factory fromData(Variant data) {
    data = data.normalise();

    Map<Piece, List<String>> winRegions = {};
    List<PieceDefinition> pieces = [PieceDefinition.empty()];
    Map<String, PieceDefinition> pieceLookup = {};
    Map<String, PieceKind> pieceIndexLookup = {};
    List<Action> actions = [...data.actions];
    data.pieceTypes.forEach((s, p) {
      int value = p.royal ? Bishop.mateUpper : p.value;
      if (data.pieceValues?.containsKey(s) ?? false) {
        value = data.pieceValues![s]!;
      }
      PieceDefinition piece = PieceDefinition(type: p, symbol: s, value: value);
      pieces.add(piece);
      pieceLookup[s] = piece;
      final pieceId = PieceKind(pieces.length - 1);
      pieceIndexLookup[s] = pieceId;
      if (p.winRegionEffects.isNotEmpty) {
        List<String> whiteWinRegions = p.winRegionEffects
            .where((e) => e.whiteRegion != null)
            .map((e) => e.whiteRegion!)
            .toList();
        List<String> blackWinRegions = p.winRegionEffects
            .where((e) => e.blackRegion != null)
            .map((e) => e.blackRegion!)
            .toList();
        if (whiteWinRegions.isNotEmpty) {
          winRegions[.from(pieceId, .white)] = whiteWinRegions;
        }
        if (blackWinRegions.isNotEmpty) {
          winRegions[.from(pieceId, .black)] = blackWinRegions;
        }
      }
      actions.addAll(p.actions.map((e) => e.forPieceType(pieceId)));
    });

    Map<ActionEvent, List<Action>> actionsByEvent = {
      for (final e in ActionEvent.values)
        e: actions.where((a) => a.event == e).toList(),
    };

    Map<PieceKind, List<PieceKind>>? promoMap = {};
    for (final p in pieces.asMap().entries) {
      final promotesTo = p.value.type.promoOptions.promotesTo;
      if (promotesTo == null) continue;
      promoMap[PieceKind(p.key)] = promotesTo
          .map((e) => pieceIndexLookup[e]!)
          .toList();
    }
    if (promoMap.isEmpty) promoMap = null;

    final formatters = [...defaultMoveFormatters];

    BuiltVariant bv = BuiltVariant(
      data: data,
      pieces: pieces,
      pieceLookup: pieceLookup,
      pieceIndexLookup: pieceIndexLookup,
      promotionPieces: pieces
          .asMap()
          .entries
          .where((e) => e.value.type.promoOptions.canPromoteTo)
          .map((e) => PieceKind(e.key))
          .toList(),
      promotablePieces: pieces
          .asMap()
          .entries
          .where((e) => e.value.type.promoOptions.canPromote)
          .map((e) => PieceKind(e.key))
          .toList(),
      promoLimits: data.promotionOptions.pieceLimits?.map(
        (k, v) => MapEntry(pieceIndexLookup[k]!, v),
      ),
      promoMap: promoMap,
      royalPiece: PieceKind(pieces.indexWhere((p) => p.type.royal)),
      epPiece: data.enPassant
          ? PieceKind(pieces.indexWhere((p) => p.type.enPassantable))
          : .invalid,
      castlingPiece: data.castling
          ? PieceKind(pieces.indexWhere((p) => p.type.castling))
          : .invalid,
      rookPiece: data.castling
          ? PieceKind(
              pieces.indexWhere(
                (p) => p.symbol == data.castlingOptions.rookPiece,
              ),
            )
          : .invalid,
      materialConditions: data.materialConditions.convert(pieces),
      regions: data.regions.map((k, v) => MapEntry(k, v.build(data.boardSize))),
      winRegions: winRegions,
      actions: actions,
      actionsByEvent: actionsByEvent,
      excludedHandPieces: {
        for (final s in data.handOptions.excludedPieces)
          if (pieceIndexLookup.containsKey(s)) pieceIndexLookup[s]!,
      },
    );

    bv = bv.copyWith(
      firstMoveChecker: data.firstMoveOptions.build(bv),
      stateTransformer: data.stateTransformer?.build(bv),
      moveGenerators: data.moveGenerators.map((e) => e.build(bv)).toList(),
      moveProcessors: Map.fromEntries(
        data.moveProcessors.map((e) => MapEntry(e.type, e.build(bv))),
      ),
      algebraicMoveFormatters: Map.fromEntries(
        formatters.map((e) => MapEntry(e.type, e.algebraic(bv))),
      ),
      prettyMoveFormatters: Map.fromEntries(
        formatters.map((e) => MapEntry(e.type, e.pretty(bv))),
      ),
      promotionBuilder: data.promotionOptions.build(bv),
    );
    // It's like this so the drop builder can depend on the promotion builder.
    bv = bv.copyWith(dropBuilder: data.handOptions.dropBuilder.build(bv));
    bv = bv.copyWith(passChecker: data.passOptions.build(bv));

    return bv;
  }

  factory standard() => BuiltVariant.fromData(Variant.standard());

  PieceType pieceType(Piece piece, [SquareIndex? square]) {
    // TODO: make this more efficient by building some of these values in advance
    final pd = pieces[piece.kind.value];
    if (square == null ||
        !hasRegions ||
        pd.type.regionEffects.isEmpty ||
        !boardSize.onBoard(square)) {
      return pd.type;
    }
    List<RegionEffect> effects = pd.type.changePieceRegionEffects;
    if (effects.isEmpty) {
      return pd.type;
    }
    List<String> matchedRegions = [];
    for (final region in regions.entries) {
      if (boardSize.inRegion(square, region.value)) {
        matchedRegions.add(region.key);
      }
    }
    for (RegionEffect re in effects) {
      if (matchedRegions.contains(
        piece.colour == Bishop.white ? re.whiteRegion : re.blackRegion,
      )) {
        return re.pieceType!;
      }
    }
    return pd.type;
  }

  /// For use with restricted movement regions - determines whether it is
  /// allowed for [piece] to move to [square].
  bool allowMovement(Piece piece, SquareIndex square) {
    final pd = pieces[piece.kind.value];
    if (regions.isEmpty || pd.type.regionEffects.isEmpty) {
      return true;
    }
    List<RegionEffect> effects = pd.type.restrictMovementRegionEffects;
    if (effects.isEmpty) {
      return true;
    }
    String? regionId = effects.first.regionForPlayer(piece.colour);
    if (regionId == null) return true;

    final region = regions[regionId];
    if (region == null) return true;
    return region.containsSquare(square);
  }

  /// Determins whether [piece] (including colour) is in one of its win
  /// regions, if it has any.
  bool inWinRegion(Piece piece, SquareIndex square) {
    if (!pieceHasWinRegions(piece)) return false;

    for (String r in winRegions[piece]!) {
      final region = regions[r];
      if (region == null) continue;
      if (region.containsSquare(square)) {
        return true;
      }
    }

    return false;
  }

  PieceKind pieceIndex(String symbol) =>
      PieceKind(pieces.indexWhere((p) => p.symbol == symbol));
  List<PieceKind> pieceIndices(List<String> symbols) =>
      symbols.map(pieceIndex).where((p) => p.value >= 0).toList();

  String pieceSymbol(PieceKind type, [Colour colour = .white]) =>
      pieces[type.value].char(colour);

  Piece pieceFromSymbol(String symbol) {
    final upper = symbol.toUpperCase();
    final type = pieceIndex(upper);
    return Piece.from(type, symbol == upper ? .white : .black);
  }

  /// A human-friendly name.
  String get name => data.name;

  /// The size of the board.
  BoardSize get boardSize => data.boardSize;

  /// The pieces to be used in this variant, in the form symbol: pieceType.
  /// Symbols are single uppercase letters, such as 'P' (pawn) or 'N' (knight).
  Map<String, PieceType> get pieceTypes => data.pieceTypes;

  /// The first piece type in the piece map that's promotable.
  PieceKind get defaultPromotablePiece => promotablePieces.first;

  /// The castling rules for this VariantData.
  CastlingOptions get castlingOptions => data.castlingOptions;

  GameEndConditionSet get gameEndConditions => data.gameEndConditions;
  OutputOptions get outputOptions => data.outputOptions;

  /// A full starting position, specified as a
  /// [FEN string](https://en.wikipedia.org/wiki/Forsyth–Edwards_Notation).
  String? get startPosition => data.startPosition;

  /// A builder function for variants with variable start positions, such as Chess 960.
  StartPositionBuilder? get startPosBuilder => data.startPosBuilder;

  /// Is promotion enabled?
  bool get promotion => promotionBuilder != null;

  /// Is en passant allowed in this variant?
  bool get enPassant => data.enPassant;

  /// Set this to 100 for the 50-move rule in standard chess.
  int? get halfMoveDraw => data.halfMoveDraw;

  /// Set this to 3 for the threefold repeition rule in standard chess.
  int? get repetitionDraw => data.repetitionDraw;

  /// If this is true, it is impossible to make a move that checks anyone.
  bool get forbidChecks => data.forbidChecks;

  /// If this is set, non-capturing moves cannot be played while capturing
  /// moves are available. Examples are Antichess and Draughts.
  ForcedCapture? get forcedCapture => data.forcedCapture;

  /// Are hands enabled in this variant? For example, Crazyhouse.
  bool get handsEnabled => data.handOptions.enableHands;

  bool get addCapturesToHand => data.handOptions.addCapturesToHand;

  /// Whether promotions consume the promoted piece from a hand.
  bool get promoteFromHand =>
      data.promotionOptions is HandPromotion &&
      (data.promotionOptions as HandPromotion).consumeFromHand;

  /// Whether [HandPromotion] draws promoted pieces from the opponent's hand.
  bool get promoteFromOpponentHand =>
      data.promotionOptions is HandPromotion &&
      (data.promotionOptions as HandPromotion).useOpponentHand;

  /// Whether promotions record the original piece type in `internalType`.
  bool get setPromotionInternalType => data.promotionOptions.setInternalType;

  /// What type of gating, if any, is used in this variant?
  GatingMode get gatingMode => data.gatingMode;

  /// Whether this variant has pass moves.
  bool get hasPass => passChecker != null;

  /// The relative values of pieces. These are usually already set in the [PieceType]
  /// definitions, so only use this if you want to override those.
  /// For example, you have a variant where a pawn is worth 200 instead of 100,
  /// but you still want to use the normal pawn definition.
  Map<String, int>? get pieceValues => data.pieceValues;

  /// Whether this variant supports castling.
  bool get castling => data.castling;

  /// Whether this variant involves gating.
  bool get gating => data.gating;

  /// Whether this variant has any region definitions.
  bool get hasRegions => regions.isNotEmpty;

  /// Whether this variant has any win regions.
  bool get hasWinRegions => winRegions.isNotEmpty;

  /// [piece] should contain its colour.
  bool pieceHasWinRegions(Piece piece) => winRegions.containsKey(piece);

  /// Whether this variant has actions for [event].
  bool hasActionsForEvent(ActionEvent event) =>
      actionsByEvent[event]!.isNotEmpty;

  /// Whether this variant has custom move generators.
  bool get hasMoveGenerators => moveGenerators.isNotEmpty;

  Iterable<Move> generateCustomMoves({
    required BishopState state,
    required Colour player,
    MoveGenParams params = MoveGenParams.normal,
  }) => moveGenerators
      .map((e) => e(state: state, player: player, params: params))
      .expand((e) => e);

  BishopState? makeCustomMove(MoveProcessorParams params) =>
      moveProcessors[params.move.runtimeType]?.call(params);

  /// Generates all actions for [trigger].
  Iterable<Action> actionsForTrigger(
    ActionTrigger trigger, {
    bool checkPrecondition = true,
  }) => checkPrecondition
      ? actionsByEvent[trigger.event]!.where(
          (e) => e.precondition?.call(trigger) ?? true,
        )
      : actionsByEvent[trigger.event]!;

  /// Generates all effects for all actions triggered by [trigger].
  List<ActionEffect> executeActions(ActionTrigger trigger) {
    List<ActionEffect> effects = [];
    for (Action action in actionsByEvent[trigger.event]!) {
      if (action.condition?.call(trigger) ?? true) {
        effects.addAll(action.action(trigger));
      }
    }
    return effects;
  }

  /// Returns kinds of pieces that can be promoted to.
  List<PieceKind> getPromoPieces({
    BishopState? state,
    PieceKind? pieceIndex,
  }) {
    bool checkPromoMap = promoMap != null && pieceIndex != null;
    bool checkLimits = promoLimits != null && state != null;
    if (!checkPromoMap && !checkLimits) return promotionPieces;

    List<PieceKind> promoPieces = checkPromoMap
        ? [...promoMap![pieceIndex] ?? promotionPieces]
        : [...promotionPieces];

    if (checkLimits) {
      for (final p in promoLimits!.keys) {
        if (promoPieces.contains(p)) {
          int remaining =
              promoLimits![p]! - state.pieces[Piece.from(p, state.turn).value];
          if (remaining < 1) {
            promoPieces.remove(p);
          }
        }
      }
    }

    return promoPieces;
  }

  /// Generates all possible moves for the [base] move,
  /// given [state] and [pieceType].
  List<StandardMove>? generatePromotionMoves({
    required StandardMove base,
    required BishopState state,
    PieceType? pieceType,
  }) {
    if (promotionBuilder == null) return null;
    final square = state.board[base.from];
    pieceType ??= this.pieceType(square.piece, base.from);
    if (!pieceType.promoOptions.canPromote) return null;

    final params = PromotionParams(
      move: base,
      state: state,
      variant: this,
      pieceType: pieceType,
      promoPieces: getPromoPieces(
        state: state,
        pieceIndex: square.kind,
      ),
    );

    return promotionBuilder!(params);
  }

  /// Generate all drop moves for player [colour] in [state].
  List<Move>? generateDrops({
    required BishopState state,
    required Colour colour,
  }) {
    if (dropBuilder == null) return null;
    final params = MoveParams(colour: colour, state: state, variant: this);
    return dropBuilder!(params);
  }

  /// Determines whether player [colour] can pass their turn in [state].
  bool canPass({required BishopState state, required Colour colour}) =>
      passChecker?.call(
        MoveParams(colour: colour, state: state, variant: this),
      ) ??
      false;

  bool canFirstMove({
    required BishopState state,
    required SquareIndex from,
    required Colour colour,
    required MoveDefinition moveDefinition,
  }) =>
      firstMoveChecker?.call(
        PieceMoveParams(
          colour: colour,
          state: state,
          variant: this,
          from: from,
          moveDefinition: moveDefinition,
        ),
      ) ??
      false;

  BishopState transformState(BishopState state, [Colour? player]) =>
      stateTransformer?.call(state, player) ?? state;

  // String toAlgebraic(Move move, BishopState state) =>
  //     algebraicMoveFormatters[move.runtimeType]!(move, state);

  Map<int, int> capturedPieces(
    BishopState state, {
    String? startPos,
    int? seed,
  }) {
    final pieces = pieceMapStrToInt(
      countPiecesInFen(startPos ?? data.getStartPosition(seed: seed)),
      fullPiece: true,
    );
    final currentPieces = state.pieces.asMap();
    for (final p in currentPieces.entries) {
      if (p.value == 0) continue;
      pieces[p.key] = pieces[p.key]! - p.value;
    }
    pieces.removeWhere((k, v) => v < 1);
    return pieces;
  }

  Map<String, int> capturedPiecesStr(
    BishopState state, {
    String? startPos,
    int? seed,
  }) => pieceMapIntToStr(
    capturedPieces(state, startPos: startPos, seed: seed),
    fullPiece: true,
  );

  Map<int, T> pieceMapStrToInt<T>(
    Map<String, T> input, {
    bool fullPiece = false,
  }) => input.map(
    (k, v) => MapEntry<int, T>(
      fullPiece ? pieceFromSymbol(k).value : pieceIndex(k.toUpperCase()).value,
      v,
    ),
  );

  Map<String, T> pieceMapIntToStr<T>(
    Map<int, T> input, {
    bool fullPiece = false,
  }) => input.map(
    (k, v) => MapEntry<String, T>(
      fullPiece
          ? pieceSymbol(Piece(k).kind, Piece(k).colour)
          : pieces[k].symbol,
      v,
    ),
  );

  @override
  String toString() => name;
}
