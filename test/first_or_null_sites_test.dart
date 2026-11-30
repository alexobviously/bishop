import 'package:bishop/bishop.dart';
import 'package:test/test.dart';

class _UnregisteredObject;

void main() {
  group('ActionEvent.import', () {
    test('returns matching event for known names', () {
      expect(ActionEvent.import('beforeMove'), ActionEvent.beforeMove);
      expect(ActionEvent.import('afterMove'), ActionEvent.afterMove);
    });

    test('falls back to afterMove for null or unknown names', () {
      expect(ActionEvent.import(null), ActionEvent.afterMove);
      expect(ActionEvent.import('unknownEvent'), ActionEvent.afterMove);
    });
  });

  group('Variants.match and variantFromString', () {
    test('matches exact names and alt names case/space-insensitively', () {
      expect(Variants.match('chess'), Variants.chess);
      expect(Variants.match('CHESS 960'), Variants.chess960);
      expect(Variants.match('New Zealand Chess'), Variants.newZealand);
    });

    test('matches partial names when allowIncomplete is true', () {
      expect(Variants.match('atom'), Variants.atomic);
      expect(Variants.match('dobutsusho'), Variants.dobutsu);
    });

    test('matches inverse partial names when allowIncomplete is true', () {
      expect(Variants.match('chessvariant'), Variants.chess);
      expect(Variants.match('Three Kings Chess Extra'), Variants.threeKings);
    });

    test('returns null for partial or inverse partial when allowIncomplete is false', () {
      expect(Variants.match('atom', allowIncomplete: false), isNull);
      expect(Variants.match('chessvariant', allowIncomplete: false), isNull);
      expect(Variants.match('chess', allowIncomplete: false), Variants.chess);
    });

    test('returns null for unmatched variant names', () {
      expect(Variants.match('nonexistentvariant'), isNull);
    });

    test('variantFromString builds matched variant or returns null', () {
      expect(variantFromString('chess')?.name, 'Chess');
      expect(variantFromString('atom')?.name, 'Atomic Chess');
      expect(variantFromString('atom', allowIncomplete: false), isNull);
      expect(variantFromString('nonexistentvariant'), isNull);
    });
  });

  group('BishopSerialisation.build and export', () {
    test('build constructs object for matching adapter id', () {
      final built = BishopSerialisation.build<PassOptions>(
        'bishop.pass.standard',
      );
      expect(built, isA<StandardPass>());
    });

    test('build handles missing adapter according to strict flag', () {
      expect(
        () => BishopSerialisation.build<PassOptions>('bishop.missing.adapter'),
        throwsA(isA<BishopException>()),
      );
      expect(
        BishopSerialisation.build<PassOptions>(
          'bishop.missing.adapter',
          strict: false,
        ),
        isNull,
      );
    });

    test('export serialises object for matching adapter type', () {
      final exported = BishopSerialisation.export(const StandardPass());
      expect(exported, 'bishop.pass.standard');
    });

    test('export handles missing adapter according to strict flag', () {
      expect(
        () => BishopSerialisation.export(_UnregisteredObject()),
        throwsA(isA<BishopException>()),
      );
      expect(
        BishopSerialisation.export(_UnregisteredObject(), strict: false),
        isNull,
      );
    });
  });

  group('MoveDefListExtension direction checks', () {
    const ortho = StandardMoveDefinition(direction: Direction(1, 0));
    const diag = StandardMoveDefinition(direction: Direction(1, 1));
    const oblique = StandardMoveDefinition(direction: Direction(2, 1));

    test('hasOrthogonal returns true only when an orthogonal move exists', () {
      expect([ortho].hasOrthogonal, isTrue);
      expect([diag, oblique].hasOrthogonal, isFalse);
      expect(const <StandardMoveDefinition>[].hasOrthogonal, isFalse);
    });

    test('hasDiagonal returns true only when a diagonal move exists', () {
      expect([diag].hasDiagonal, isTrue);
      expect([ortho, oblique].hasDiagonal, isFalse);
      expect(const <StandardMoveDefinition>[].hasDiagonal, isFalse);
    });

    test('hasOblique returns true only when an oblique move exists', () {
      expect([oblique].hasOblique, isTrue);
      expect([ortho, diag].hasOblique, isFalse);
      expect(const <StandardMoveDefinition>[].hasOblique, isFalse);
    });
  });
}
