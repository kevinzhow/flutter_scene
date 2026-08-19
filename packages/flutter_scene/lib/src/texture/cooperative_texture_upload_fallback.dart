import 'dart:typed_data';

import 'package:flutter_scene/src/gpu/gpu.dart' as gpu;

/// Web keeps its existing upload path until the WebGL shim exposes regional
/// copies. The checkpoint still lets callers continue on a later frame.
Future<void> uploadTextureCooperatively({
  required gpu.Texture texture,
  required ByteData bytes,
  required int mipLevel,
  required int slice,
  required int maxChunkBytes,
  required Future<void> Function() checkpoint,
}) async {
  texture.overwrite(bytes, mipLevel: mipLevel, slice: slice);
  await checkpoint();
}
