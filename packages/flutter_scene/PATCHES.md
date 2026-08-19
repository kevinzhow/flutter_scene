# KanaOrigin flutter_scene loading fork

This branch is based on `flutter_scene-0.20.0` (MIT) because its public API
does not provide a way to remove two UI-isolate stalls from `.fsceneb` loads.

KanaOrigin's local changes are intentionally limited to the loading path:

- load a precomputed 64x64 RGBA16F BRDF LUT instead of integrating 4,194,304
  GGX samples during the first `Scene` construction;
- optionally parse `.fsceneb` containers on a background isolate;
- optionally realize node graphs and upload geometry/texture payloads
  cooperatively, yielding after a configurable UI-frame budget; large native
  textures use regional buffer-to-texture copies so full resolution is kept;
- rescale non-block-aligned offline model textures by at most two texels so
  they remain KTX2-compressed instead of falling back to multi-megabyte raw
  RGBA payloads;
- preserve the original synchronous/default behavior for other callers.
- adopt Dart 3.13's equivalent null-aware collection syntax in one existing
  physics helper so the fork remains analyzer-clean.

The LUT can be regenerated with:

```sh
dart run tool/generate_brdf_lut.dart
```

The fork can be retired once upstream exposes an equivalent precomputed LUT
and cooperative `.fsceneb` loading API.
