import '../../../../geo/domain/entities/region.dart';

String _core(String s) => s
    .toLowerCase()
    .replaceAll('viloyati', '')
    .replaceAll('shahri', '')
    .replaceAll('tumani', '')
    .replaceAll('respublikasi', '')
    .replaceAll(RegExp(r"[`'’]"), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

Region? matchRegionFromAddress(String? address, List<Region> regions) {
  if (address == null || address.isEmpty || regions.isEmpty) return null;
  final a = _core(address);
  if (a.isEmpty) return null;
  // Longest core first so a more specific name wins.
  final sorted = [...regions]
    ..sort((x, y) => _core(y.name).length.compareTo(_core(x.name).length));
  for (final r in sorted) {
    final c = _core(r.name);
    if (c.isEmpty) continue;
    if (a.contains(c)) return r;
  }
  return null;
}
