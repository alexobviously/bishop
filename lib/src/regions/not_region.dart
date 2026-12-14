part of 'regions.dart';

/// A region that contains every square on the board not in [region].
class const NotRegion(final BoardRegion region) extends BoardRegion {
  factory fromJson(Map<String, dynamic> json) =>
      NotRegion(BoardRegion.fromJson(json['region']));

  @override
  bool contains(int file, int rank) => !region.contains(file, rank);

  @override
  Set<SquareIndex> squares(BoardSize size) =>
      RectRegion.lrbt(0, size.maxFile, 0, size.maxRank)
          .squares(size)
          .toSet()
          .difference(region.squares(size).toSet());

  @override
  NotRegion translate(int x, int y) => NotRegion(region.translate(x, y));

  @override
  Map<String, dynamic> toJson() => {
    'type': 'not',
    'region': region.toJson(),
  };

  @override
  String toString() => 'Not($region)';
}
