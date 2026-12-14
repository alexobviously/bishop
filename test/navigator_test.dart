import 'package:bishop/bishop.dart';
import 'package:test/test.dart';

void main() {
  group('GameNavigator', () {
    test('dispose closes stream and prevents further emissions', () async {
      final nav = GameNavigator();
      expect(nav.isDisposed, isFalse);

      var streamDone = false;
      final emitted = <NavigatorNode>[];
      final sub = nav.stream.listen(
        emitted.add,
        onDone: () => streamDone = true,
      );

      final n1 = nav.makeMoveString('e2e4');
      expect(n1, isNotNull);
      await Future<void>.delayed(Duration.zero);
      expect(emitted, hasLength(1));

      await nav.dispose();
      expect(nav.isDisposed, isTrue);
      expect(streamDone, isTrue);

      // Navigating after dispose does not throw on a closed controller.
      expect(nav.previous(), isNotNull);
      await sub.cancel();
    });

    test('makeMove and makeMoveString create and follow branches', () {
      final g = Game();
      g.makeMultipleMoves(['e2e4', 'e7e5', 'g1f3']);
      final nav = GameNavigator(game: g, startAtEnd: true);

      expect(nav.index, equals(3));
      expect(nav.mainLine, hasLength(4));

      // Step back to 1. e4 e5 and play an alternative move (2. Bc4)
      nav.previous();
      expect(nav.index, equals(2));
      expect(nav.branches, hasLength(1));

      final bc4 = nav.makeMoveString('f1c4');
      expect(bc4, isNotNull);
      expect(nav.current, equals(bc4));
      expect(nav.index, equals(3));
      expect(bc4!.moveMeta?.formatted, equals('Bc4'));

      // Stepping back shows both branches (mainline Nf3 + new branch Bc4)
      nav.previous();
      expect(nav.branches, hasLength(2));

      // Playing the existing mainline move follows the existing node rather than
      // creating a duplicate branch.
      final existingNf3 = nav.branches.first;
      final followed = nav.makeMove(existingNf3.gameState.move!);
      expect(followed, same(existingNf3));
      expect(nav.current, same(existingNf3));
      nav.previous();
      expect(nav.branches, hasLength(2));

      // Playing the existing alternative move via makeMoveString also follows it.
      final followedBc4 = nav.makeMoveString('f1c4');
      expect(followedBc4, same(bc4));
      nav.previous();
      expect(nav.branches, hasLength(2));
    });

    test('makeMoveString returns null for illegal or invalid moves', () {
      final nav = GameNavigator();
      expect(nav.makeMoveString('e2e5'), isNull);
      expect(nav.makeMoveString('invalid'), isNull);
      expect(nav.index, equals(0));
      expect(nav.branches, isEmpty);
    });
  });
}
