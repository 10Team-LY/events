import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/core/map/services/map_style_service.dart';

void main() {
  group('MapStyleService Style Patching', () {
    test('patches symbol layers to prioritize Arabic labels', () {
      final rawStyle = {
        'version': 8,
        'layers': [
          {
            'id': 'background-layer',
            'type': 'background',
            'paint': {'background-color': '#000000'},
          },
          {
            'id': 'place-labels',
            'type': 'symbol',
            'layout': {
              'text-field': ['get', 'name'],
              'text-size': 12,
            },
          },
          {
            'id': 'road-lines',
            'type': 'line',
            'paint': {'line-color': '#ffffff'},
          },
        ],
      };

      final patched = MapStyleService.patchStyleForArabic(rawStyle);
      final layers = patched['layers'] as List;

      // Background and line layers are unchanged
      expect(layers[0]['type'], equals('background'));
      expect(layers[2]['type'], equals('line'));

      // Symbol layer text-field is patched with coalesce
      final symbolLayer = layers[1] as Map<String, dynamic>;
      final textField = symbolLayer['layout']['text-field'] as List;

      expect(textField[0], equals('coalesce'));
      expect(textField[1], equals(['get', 'name:ar']));
      expect(textField[2], equals(['get', 'name:en']));
      expect(textField[3], equals(['get', 'name']));
    });

    test('preserves existing coalesce expression while injecting Arabic preference first', () {
      final rawStyle = {
        'version': 8,
        'layers': [
          {
            'id': 'city-labels',
            'type': 'symbol',
            'layout': {
              'text-field': [
                'coalesce',
                ['get', 'name_en'],
                ['get', 'name'],
              ],
            },
          },
        ],
      };

      final patched = MapStyleService.patchStyleForArabic(rawStyle);
      final layers = patched['layers'] as List;
      final textField = layers[0]['layout']['text-field'] as List;

      expect(textField[0], equals('coalesce'));
      expect(textField[1], equals(['get', 'name:ar']));
      expect(textField[2], equals(['get', 'name_en']));
      expect(textField[3], equals(['get', 'name']));
    });

    test('handles styles without symbol layers safely', () {
      final emptyStyle = {'version': 8, 'layers': <dynamic>[]};
      final patched = MapStyleService.patchStyleForArabic(emptyStyle);
      expect((patched['layers'] as List).isEmpty, isTrue);
    });
  });
}

