part of 'regions.dart';

/// A region that contains the intersection of [regions], i.e. all squares that
/// are in all of the [regions].
class const IntersectRegion(
  final List<BoardRegion> regions,
) extends BoardRegion {
  factory fromJson(Map<String, dynamic> json) => IntersectRegion(
    (json['regions'] as List).map((e) => BoardRegion.fromJson(e)).toList(),
  );

  @override
  bool contains(int file, int rank) =>
      regions.where((e) => !e.contains(file, rank)).firstOrNull == null;

  @override
  Set<SquareIndex> squares(BoardSize size) => regions.fold<Set<SquareIndex>>(
    regions.first.squares(size).toSet(),
    (a, b) => a.intersection(b.squares(size).toSet()),
  );

  @override
  IntersectRegion translate(int x, int y) =>
      IntersectRegion(regions.map((e) => e.translate(x, y)).toList());

  @override
  Map<String, dynamic> toJson() => {
    'type': 'intersect',
    'regions': [...regions.map((e) => e.toJson())],
  };

  @override
  String toString() =>
      'Intersection('
      '${regions.map((e) => e.toString()).join(', ')})';

  @override
  IntersectRegion operator &(BoardRegion other) =>
      IntersectRegion([...regions, other]);
}
