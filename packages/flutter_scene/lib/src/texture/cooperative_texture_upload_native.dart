import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_scene/src/gpu/gpu.dart' as gpu;
import 'package:flutter_scene/src/texture/texture_upload_plan.dart';

Future<void> uploadTextureCooperatively({
  required gpu.Texture texture,
  required ByteData bytes,
  required int mipLevel,
  required int slice,
  required int maxChunkBytes,
  required Future<void> Function() checkpoint,
}) async {
  final List<TextureUploadChunk> chunks = planTextureUpload(
    width: texture.getMipLevelWidth(mipLevel),
    height: texture.getMipLevelHeight(mipLevel),
    blockWidth: texture.format.blockWidth,
    blockHeight: texture.format.blockHeight,
    bytesPerBlock: texture.format.bytesPerBlock,
    maxChunkBytes: maxChunkBytes,
  );
  final int expectedLength = chunks.fold<int>(
    0,
    (int total, TextureUploadChunk chunk) => total + chunk.lengthInBytes,
  );
  if (bytes.lengthInBytes != expectedLength) {
    throw ArgumentError.value(
      bytes.lengthInBytes,
      'bytes',
      'expected $expectedLength bytes for mip level $mipLevel',
    );
  }

  // Small levels are already below the synchronous budget. Avoid command
  // buffer setup for the tail of a mip chain.
  if (chunks.length == 1 && bytes.lengthInBytes <= maxChunkBytes) {
    texture.overwrite(bytes, mipLevel: mipLevel, slice: slice);
    await checkpoint();
    return;
  }

  final int stagingLength = chunks.fold<int>(
    0,
    (int largest, TextureUploadChunk chunk) =>
        math.max(largest, chunk.lengthInBytes),
  );
  final gpu.DeviceBuffer staging = gpu.gpuContext.createDeviceBuffer(
    gpu.StorageMode.hostVisible,
    stagingLength,
  );

  for (final TextureUploadChunk chunk in chunks) {
    final ByteData source = ByteData.sublistView(
      bytes,
      chunk.sourceOffsetInBytes,
      chunk.sourceOffsetInBytes + chunk.lengthInBytes,
    );
    if (!staging.overwrite(source)) {
      throw StateError('Failed to stage a texture upload chunk');
    }
    staging.flush(lengthInBytes: chunk.lengthInBytes);

    final gpu.CommandBuffer commandBuffer = gpu.gpuContext
        .createCommandBuffer();
    commandBuffer.copyBufferToTexture(
      gpu.BufferView(
        staging,
        offsetInBytes: 0,
        lengthInBytes: chunk.lengthInBytes,
      ),
      gpu.TextureRegion(
        texture,
        y: chunk.y,
        width: texture.getMipLevelWidth(mipLevel),
        height: chunk.height,
        mipLevel: mipLevel,
        slice: slice,
      ),
    );
    await _submitAndWait(commandBuffer);
    await checkpoint();
  }
}

Future<void> _submitAndWait(gpu.CommandBuffer commandBuffer) {
  final Completer<void> completer = Completer<void>();
  commandBuffer.submit(
    completionCallback: (bool success) {
      if (success) {
        completer.complete();
      } else {
        completer.completeError(StateError('Texture upload command failed'));
      }
    },
  );
  return completer.future;
}
