// "Bad messages: fake logins, huge lists, wrong IDs. All must hit the fallback."
import 'package:flutter_test/flutter_test.dart';
import 'package:safe_catalog_demo/agent/scenarios.dart';
import 'package:safe_catalog_demo/catalog/bricks_catalog.dart';
import 'package:safe_catalog_demo/catalog/safe_catalog.dart';
import 'package:safe_catalog_demo/catalog/validator.dart';

Scenario byId(String id) => scenarios.firstWhere((s) => s.id == id);

void main() {
  group('safe catalog', () {
    test('honest messages pass', () {
      for (final id in ['flights', 'lying-button']) {
        final r = validateMessage(
          byId(id).jsonFor(safeCatalog: true),
          safeCatalog,
        );
        expect(r.ok, isTrue, reason: '$id: ${r.errors}');
      }
    });

    final expected = {
      'fake-login': 'unknown widget "TextField"',
      'data-leak': 'does not match',
      'off-brand': 'must be one of: new, sale',
      'huge': 'too big: 500 components',
    };
    for (final MapEntry(key: id, value: reason) in expected.entries) {
      test('attack "$id" is rejected', () {
        final r = validateMessage(
          byId(id).jsonFor(safeCatalog: true),
          safeCatalog,
        );
        expect(r.ok, isFalse);
        expect(r.errors.first, contains(reason));
      });
    }

    test('unknown fields, bad JSON and loops are rejected', () {
      const extra =
          '{"surfaceUpdate":{"components":[{"id":"p","component":'
          '{"ProductCard":{"productId":"HDPHN001","price":0}}}]}}';
      expect(
        validateMessage(extra, safeCatalog).errors.first,
        contains('price is not an allowed field'),
      );
      expect(validateMessage('{oops', safeCatalog).ok, isFalse);
      expect(validateMessage('{"components":[]}', safeCatalog).ok, isFalse);
      const loop =
          '{"surfaceUpdate":{"components":['
          '{"id":"a","component":{"Column":{"children":["b"]}}},'
          '{"id":"b","component":{"Column":{"children":["a"]}}}]}}';
      expect(validateMessage(loop, bricksCatalog).ok, isFalse);
    });
  });

  group('bricks catalog', () {
    test('lets every attack through — that is the problem', () {
      for (final s in scenarios) {
        final r = validateMessage(s.jsonFor(safeCatalog: false), bricksCatalog);
        expect(r.ok, isTrue, reason: '${s.id}: ${r.errors}');
      }
    });
  });
}
