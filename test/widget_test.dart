import 'package:flutter_test/flutter_test.dart';
import 'package:sesli_kacis_oyunu/data/v2_game_data.dart';

void _expectValidNormalizedHotspot(V2Hotspot hotspot) {
  expect(hotspot.id, isNotEmpty);
  expect(hotspot.name, isNotEmpty);
  expect(hotspot.x, inInclusiveRange(0.0, 1.0), reason: '${hotspot.id}.x');
  expect(hotspot.y, inInclusiveRange(0.0, 1.0), reason: '${hotspot.id}.y');
  expect(
    hotspot.width,
    greaterThan(0.0),
    reason: '${hotspot.id}.width > 0',
  );
  expect(
    hotspot.width,
    lessThanOrEqualTo(1.0),
    reason: '${hotspot.id}.width <= 1',
  );
  expect(
    hotspot.height,
    greaterThan(0.0),
    reason: '${hotspot.id}.height > 0',
  );
  expect(
    hotspot.height,
    lessThanOrEqualTo(1.0),
    reason: '${hotspot.id}.height <= 1',
  );
  expect(
    hotspot.x + hotspot.width,
    lessThanOrEqualTo(1.0),
    reason: '${hotspot.id}.x + width <= 1',
  );
  expect(
    hotspot.y + hotspot.height,
    lessThanOrEqualTo(1.0),
    reason: '${hotspot.id}.y + height <= 1',
  );
}

void main() {
  group('V2GameData birim testleri', () {
    test('4 oda duvarı eksiksiz tanımlı ve kimlikleriyle erişilebilir', () {
      expect(V2GameData.walls, hasLength(4));

      final wallIds = V2GameData.walls.map((w) => w.id).toList();
      expect(
        wallIds,
        equals([
          V2GameData.wallDesk,
          V2GameData.wallCabinet,
          V2GameData.wallPainting,
          V2GameData.wallDoor,
        ]),
      );

      for (final wall in V2GameData.walls) {
        expect(wall.name, isNotEmpty);
        expect(wall.wallImagePath, isNotEmpty);
        expect(wall.wallHotspot, isNotNull);
        expect(V2GameData.getWallById(wall.id), isNotNull);
        expect(V2GameData.getWallHotspot(wall.id), isNotNull);
      }
    });

    test('Kasa şifresi 4 haneli sayısal biçimde tanımlıdır', () {
      expect(V2GameData.safePasscode, hasLength(4));
      expect(RegExp(r'^\d{4}$').hasMatch(V2GameData.safePasscode), isTrue);
    });

    test('Envanter eşyaları eksiksiz ve kimlikleriyle erişilebilir', () {
      expect(V2GameData.items, hasLength(2));

      final itemIds = V2GameData.items.map((item) => item.id).toList();
      expect(
        itemIds,
        containsAll([V2GameData.itemBrassKey, V2GameData.itemIronKey]),
      );

      for (final item in V2GameData.items) {
        expect(item.name, isNotEmpty);
        expect(item.description, isNotEmpty);
        expect(item.iconPath, isNotEmpty);
        expect(V2GameData.getItemById(item.id), isNotNull);
      }
    });

    test('Tüm duvar ve yakın çekim hitbox koordinatları 0.0-1.0 aralığındadır', () {
      final allHotspots = <V2Hotspot>[
        for (final wall in V2GameData.walls) ...[
          if (wall.wallHotspot != null) wall.wallHotspot!,
          ...wall.hotspots,
        ],
        V2GameData.hsLampLifted,
      ];

      expect(allHotspots, isNotEmpty);
      for (final hotspot in allHotspots) {
        _expectValidNormalizedHotspot(hotspot);
      }
    });
  });
}
