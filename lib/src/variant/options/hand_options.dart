part of '../variant.dart';

/// Defines behaviour of hands in a variant.
class const HandOptions({
  /// Whether hands are enabled.
  final bool enableHands = false,

  /// If true, all captured opponent pieces will be added to the player's hand.
  final bool addCapturesToHand = false,

  /// Piece symbols (e.g. `['P']`) that will not be added to hand when captured.
  final List<String> excludedPieces = const [],

  final DropBuilder dropBuilder = DropBuilder.standard,
}) {
  HandOptions copyWith({
    bool? enableHands,
    bool? addCapturesToHand,
    List<String>? excludedPieces,
    DropBuilder? dropBuilder,
  }) => HandOptions(
    enableHands: enableHands ?? this.enableHands,
    addCapturesToHand: addCapturesToHand ?? this.addCapturesToHand,
    excludedPieces: excludedPieces ?? this.excludedPieces,
    dropBuilder: dropBuilder ?? this.dropBuilder,
  );

  factory fromJson(
    Map<String, dynamic> json, {
    List<BishopTypeAdapter> adapters = const [],
  }) => HandOptions(
    enableHands: json['enableHands'],
    addCapturesToHand: json['addCapturesToHand'],
    excludedPieces:
        (json['excludedPieces'] as List<dynamic>?)?.cast<String>() ?? const [],
    dropBuilder:
        (json.containsKey('dropBuilder')
            ? BishopSerialisation.build<DropBuilder>(
                json['dropBuilder'],
                adapters: adapters,
              )
            : null) ??
        DropBuilder.standard,
  );

  Map<String, dynamic> toJson({
    bool verbose = false,
    List<BishopTypeAdapter> adapters = const [],
  }) {
    return {
      'enableHands': enableHands,
      'addCapturesToHand': addCapturesToHand,
      if (verbose || excludedPieces.isNotEmpty)
        'excludedPieces': excludedPieces,
      if (verbose || dropBuilder is! StandardDropBuilder)
        'dropBuilder': BishopSerialisation.export<DropBuilder>(
          dropBuilder,
          adapters: adapters,
        ),
    };
  }

  static const disabled = HandOptions();
  static const captures = HandOptions(
    enableHands: true,
    addCapturesToHand: true,
  );
  static const enabledOnly = HandOptions(enableHands: true);
}

abstract class DropBuilder {
  const DropBuilder();

  DropBuilderFunction build(BuiltVariant variant);

  static const standard = StandardDropBuilder();
  static const unrestricted = UnrestrictedDropBuilder();

  /// Drops only in a single [region] for both players.
  /// Use `RegionDropBuilder` for separate regions or region IDs.
  factory region(BoardRegion region) => RegionDropBuilder.single(region);
}

class StandardDropBuilder extends DropBuilder {
  const StandardDropBuilder();

  @override
  DropBuilderFunction build(BuiltVariant variant) => Drops.standard();
}

class UnrestrictedDropBuilder extends DropBuilder {
  const UnrestrictedDropBuilder();

  @override
  DropBuilderFunction build(BuiltVariant variant) =>
      Drops.standard(restrictPromoPieces: false);
}

/// Allows drops only within specified regions.
/// It is possible to specify `BoardRegions` ([whiteRegion], [blackRegion]),
/// or reference regions in `Variant.regions` with [whiteId] and [blackId].
class RegionDropBuilder extends DropBuilder {
  final BoardRegion? whiteRegion;
  final BoardRegion? blackRegion;
  final String? whiteId;
  final String? blackId;

  const RegionDropBuilder({
    this.whiteRegion,
    this.blackRegion,
    this.whiteId,
    this.blackId,
  });

  factory single(BoardRegion region) =>
      RegionDropBuilder(whiteRegion: region, blackRegion: region);
  factory singleId(String id) => RegionDropBuilder(whiteId: id, blackId: id);

  @override
  DropBuilderFunction build(BuiltVariant variant) => Drops.regions(
    whiteRegion ?? (whiteId != null ? variant.regions[whiteId] : null),
    blackRegion ?? (blackId != null ? variant.regions[blackId] : null),
  );
}
