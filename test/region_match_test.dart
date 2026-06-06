import 'package:flutter_test/flutter_test.dart';
import 'package:oqyol_user/features/geo/domain/entities/region.dart';
import 'package:oqyol_user/features/orders/presentation/pages/create_flow/_region_match.dart';

// Unit tests for the region-matching algorithm (Task 1 / Task 4.2).
// matchRegionFromAddress() is a pure function: given a reverse-geocoded
// address string and the list of regions, it returns the best match.
void main() {
  const regions = [
    Region(id: '1', name: 'Andijon viloyati'),
    Region(id: '2', name: 'Toshkent shahri'),
    Region(id: '3', name: 'Toshkent viloyati'),
    Region(id: '4', name: 'Farg\'ona viloyati'),
  ];

  test('matches when the address contains an admin suffix', () {
    final r = matchRegionFromAddress('Andijon, Andijon viloyati', regions);
    expect(r?.id, '1');
  });

  test('ignores apostrophes and casing differences', () {
    final r = matchRegionFromAddress('fargona shahar markazi', regions);
    expect(r?.id, '4');
  });

  test('returns null when no region is present in the address', () {
    final r = matchRegionFromAddress('Samarqand, Registon', regions);
    expect(r, isNull);
  });

  test('returns null for empty input', () {
    expect(matchRegionFromAddress('', regions), isNull);
    expect(matchRegionFromAddress(null, regions), isNull);
  });
}
