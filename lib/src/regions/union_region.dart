part of 'regions.dart';

/// A region that contains all of the squares of each region in [regions].
class const UnionRegion(
  final List<BoardRegion> regions,
) extends BoardRegion {
  factory fromJson(Map<String, dynamic> json) => UnionRegion(
    (json['regions'] as List).map((e) => BoardRegion.fromJson(e)).toList(),
  );

  @override
  bool contains(int file, int rank) =>
      regions.where((e) => e.contains(file, rank)).firstOrNull != null;

  @override
  Set<SquareIndex> squares(BoardSize size) =>
      regions.expand((e) => e.squares(size)).toSet();

  @override
  UnionRegion translate(int x, int y) =>
      UnionRegion(regions.map((e) => e.translate(x, y)).toList());

  @override
  Map<String, dynamic> toJson() => {
    'type': 'union',
    'regions': [...regions.map((e) => e.toJson())],
  };

  @override
  String toString() => 'Union(${regions.map((e) => e.toString()).join(', ')})';

  @override
  UnionRegion operator +(BoardRegion other) => UnionRegion([...regions, other]);
}
