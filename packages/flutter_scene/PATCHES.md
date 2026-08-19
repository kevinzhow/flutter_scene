# KanaOrigin flutter_scene loading fork

This branch is based on `flutter_scene-0.22.2` (MIT). Upstream now moves image
decoding and mip generation off the main isolate, but its public API still does
not remove every UI-isolate stall from direct `.fsceneb` asset loads.

KanaOrigin's local changes are intentionally limited to the loading path:

- load a precomputed 64x64 RGBA16F DFG tile instead of integrating 4,194,304
  GGX samples during the first `Scene` construction, then combine it with
  upstream's two bundled LTC tiles;
- optionally parse `.fsceneb` containers on a background isolate;
- optionally realize node graphs and upload geometry/texture payloads
  cooperatively, yielding after a configurable UI-frame budget; large native
  textures use regional buffer-to-texture copies so full resolution is kept;
- preserve the original synchronous/default behavior for other callers;
- adopt Dart 3.13's equivalent null-aware collection syntax in one existing
  physics helper so the fork remains analyzer-clean.

The previous importer patch was retired during the 0.22.2 rebase. Upstream's
`alignForCompression` option now provides the same block-alignment behavior;
KanaOrigin enables that option at its model-build call site.

The LUT can be regenerated with:

```sh
dart run tool/generate_brdf_lut.dart
```

The remaining fork can be retired once upstream exposes an equivalent
precomputed DFG path and cooperative `.fsceneb` parsing, realization, and GPU
upload API.
