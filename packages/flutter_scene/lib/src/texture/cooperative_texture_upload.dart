import 'dart:typed_data';

import 'package:flutter_scene/src/gpu/gpu.dart' as gpu;
import 'package:flutter_scene/src/texture/cooperative_texture_upload_fallback.dart'
    if (dart.library.io) 'package:flutter_scene/src/texture/cooperative_texture_upload_native.dart'
    as backend;

/// Uploads one texture mip level in bounded pieces while allowing the caller
/// to yield between pieces.
Future<void> uploadTextureCooperatively({
  required gpu.Texture texture,
  required ByteData bytes,
  required int mipLevel,
  required int slice,
  required int maxChunkBytes,
  required Future<void> Function() checkpoint,
}) => backend.uploadTextureCooperatively(
  texture: texture,
  bytes: bytes,
  mipLevel: mipLevel,
  slice: slice,
  maxChunkBytes: maxChunkBytes,
  checkpoint: checkpoint,
);
