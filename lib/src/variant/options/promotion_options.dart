part of '../variant.dart';

abstract class const PromotionOptions({
  /// If specified, this will not allow promotion to specified piece types
  /// beyond the limits specified here.
  /// This is compiled to `<int, int>` in `BuiltVariant.pieceLimits`.
  final Map<String, int>? pieceLimits,
}) {
  /// Whether promoted pieces record their pre-promotion type in `internalType`
  /// (so e.g. Crazyhouse/Shogi revert captured promoted pieces to pawns).
  bool get setInternalType => true;

  PromotionBuilder? build(BuiltVariant variant);

  static const none = NoPromotion();

  static const standard = StandardPromotion();

  factory ranks(
    List<int> ranks, {
    Map<String, int>? pieceLimits,
  }) => StandardPromotion(ranks: ranks, pieceLimits: pieceLimits);

  /// Rules where pieces can optionally promote on [ranks], and if [forced] is
  /// true, then they will be forced to promote on [forcedRanks].
  /// This allows for rules such as those in Shogi or Grand Chess.
  factory optional({
    List<int>? ranks,
    bool forced = true,
    List<int>? forcedRanks,
    Map<String, int>? pieceLimits,
  }) => OptionalPromotion(
    ranks: ranks,
    forced: forced,
    forcedRanks: forcedRanks,
    pieceLimits: pieceLimits,
  );

  factory limited(Map<String, int>? pieceLimits) =>
      StandardPromotion(pieceLimits: pieceLimits);

  /// Creates promotion rules that restrict promotion to pieces currently in a
  /// player's hand.
  ///
  /// See [HandPromotion] for details on [ranks], [optional],
  /// [useOpponentHand], [consumeFromHand], [setInternalType], and
  /// [pieceLimits].
  factory fromHand({
    List<int>? ranks,
    bool optional = false,
    bool useOpponentHand = false,
    bool consumeFromHand = true,
    bool setInternalType = false,
    Map<String, int>? pieceLimits,
  }) => HandPromotion(
    ranks: ranks,
    optional: optional,
    useOpponentHand: useOpponentHand,
    consumeFromHand: consumeFromHand,
    setInternalType: setInternalType,
    pieceLimits: pieceLimits,
  );

  factory custom(
    PromotionBuilder? Function(BuiltVariant variant) builder,
    Map<String, int>? pieceLimits,
  ) => CustomPromotion(builder: builder, pieceLimits: pieceLimits);
}

/// No pieces are ever promoted.
class const NoPromotion() extends PromotionOptions {
  @override
  PromotionBuilder? build(BuiltVariant variant) => null;
}

/// The standard chess promotion rules.
/// If [ranks] are specified (white, black), these will be used, otherwise the
/// final ranks of the board will be used.
/// Pieces will be able to promote on the promotion rank, or anything past it.
class const StandardPromotion({
  final List<int>? ranks,
  super.pieceLimits,
  final bool optional = false,
}) extends PromotionOptions {
  @override
  PromotionBuilder build(BuiltVariant variant) {
    return Promotion.standard(
      ranks: ranks ?? [variant.boardSize.maxRank, Bishop.rank1],
      optional: optional,
    );
  }
}

/// Rules where pieces can optionally promote on [ranks], and if [forced] is
/// true, then they will be forced to promote on [forcedRanks].
/// This allows for rules such as those in Shogi or Grand Chess.
class const OptionalPromotion({
  final List<int>? ranks,
  final bool forced = true,
  final List<int>? forcedRanks,
  super.pieceLimits,
}) extends PromotionOptions {
  @override
  PromotionBuilder build(BuiltVariant variant) {
    return Promotion.optional(
      ranks: ranks ?? [variant.boardSize.maxRank, Bishop.rank1],
      forcedRanks: forced
          ? (forcedRanks ?? [variant.boardSize.maxRank, Bishop.rank1])
          : null,
    );
  }
}

/// Allows promotion only within specified regions.
/// It is possible to specify `BoardRegions` ([whiteRegion], [blackRegion]),
/// or reference regions in `Variant.regions` with [whiteId] and [blackId].
class const RegionPromotion({
  final BoardRegion? whiteRegion,
  final BoardRegion? blackRegion,
  final String? whiteId,
  final String? blackId,
  final bool optional = false,
}) extends PromotionOptions {
  @override
  PromotionBuilder build(BuiltVariant variant) => Promotion.regions(
    whiteRegion ?? (whiteId != null ? variant.regions[whiteId] : null),
    blackRegion ?? (blackId != null ? variant.regions[blackId] : null),
    optional: optional,
  );
}

/// Promotion rules that allow promoting only to pieces currently in a hand.
///
/// By default, promotes from the moving player's own hand and removes the
/// promoted piece from that hand without setting `internalType`. Set
/// [useOpponentHand] to `true` for variants like Dragonfly Chess where pawns
/// promote to pieces from the opponent's hand.
class const HandPromotion({
  /// The promotion ranks for `[white, black]`.
  ///
  /// Defaults to the furthest rank for each player when `null`.
  final List<int>? ranks,

  /// Whether promotion is optional on the promotion rank.
  ///
  /// When `false` (the default) and the source hand contains no eligible
  /// pieces, pieces are prevented from moving onto the promotion rank. When
  /// `true`, the unpromoted move remains legal even if the hand is empty.
  final bool optional = false,

  /// Whether to check and consume from the opponent's hand instead of the
  /// moving player's own hand.
  ///
  /// Defaults to `false` (own hand). Set to `true` for variants like Dragonfly
  /// Chess, where promoting reclaims a piece held by the opponent.
  final bool useOpponentHand = false,

  /// Whether promoting removes the chosen piece from the source hand.
  ///
  /// Defaults to `true`. When `false`, the hand acts purely as an eligibility
  /// filter without removing pieces from it.
  final bool consumeFromHand = true,

  /// Whether the promoted piece records its pre-promotion type in
  /// `internalType`.
  ///
  /// Defaults to `false` so pieces consumed from a hand keep their real type
  /// if later captured. Consider setting this to `true` if [consumeFromHand]
  /// is `false` and recaptured promoted pieces should revert to pawns.
  @override
  final bool setInternalType = false,

  super.pieceLimits,
}) extends PromotionOptions {
  @override
  PromotionBuilder build(BuiltVariant variant) => Promotion.hand(
    ranks: ranks ?? [variant.boardSize.maxRank, Bishop.rank1],
    optional: optional,
    useOpponentHand: useOpponentHand,
  );
}

class const CustomPromotion({
  required final PromotionBuilder? Function(BuiltVariant variant) builder,
  super.pieceLimits,
}) extends PromotionOptions {
  @override
  PromotionBuilder? build(BuiltVariant variant) => builder(variant);
}
