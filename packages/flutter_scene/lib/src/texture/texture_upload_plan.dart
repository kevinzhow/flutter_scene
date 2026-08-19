import 'package:flutter/foundation.dart';

/// A tightly packed horizontal band copied from a staging buffer into a
/// texture mip level.
@immutable
final class TextureUploadChunk {
  const TextureUploadChunk({
    required this.sourceOffsetInBytes,
    required this.lengthInBytes,
    required this.y,
    required this.height,
  });

  final int sourceOffsetInBytes;
  final int lengthInBytes;
  final int y;
  final int height;
}

/// Splits a tightly packed texture level into whole block-row bands.
///
/// A single row may exceed [maxChunkBytes]; it is still emitted whole because
/// GPU copies cannot split a compressed block row horizontally without
/// repacking it.
List<TextureUploadChunk> planTextureUpload({
  required int width,
  required int height,
  required int blockWidth,
  required int blockHeight,
  required int bytesPerBlock,
  required int maxChunkBytes,
}) {
  if (width <= 0 || height <= 0) {
    throw ArgumentError('Texture dimensions must be positive');
  }
  if (blockWidth <= 0 || blockHeight <= 0 || bytesPerBlock <= 0) {
    throw ArgumentError('Texture block dimensions must be positive');
  }
  if (maxChunkBytes <= 0) {
    throw ArgumentError.value(
      maxChunkBytes,
      'maxChunkBytes',
      'must be positive',
    );
  }

  final int blocksWide = (width + blockWidth - 1) ~/ blockWidth;
  final int blocksHigh = (height + blockHeight - 1) ~/ blockHeight;
  final int bytesPerBlockRow = blocksWide * bytesPerBlock;
  final int blockRowsPerChunk = (maxChunkBytes ~/ bytesPerBlockRow).clamp(
    1,
    blocksHigh,
  );
  final List<TextureUploadChunk> chunks = <TextureUploadChunk>[];

  var blockRow = 0;
  var sourceOffset = 0;
  while (blockRow < blocksHigh) {
    final int blockRowCount = (blocksHigh - blockRow).clamp(
      1,
      blockRowsPerChunk,
    );
    final int y = blockRow * blockHeight;
    final int bandHeight = (blockRowCount * blockHeight).clamp(1, height - y);
    final int length = blockRowCount * bytesPerBlockRow;
    chunks.add(
      TextureUploadChunk(
        sourceOffsetInBytes: sourceOffset,
        lengthInBytes: length,
        y: y,
        height: bandHeight,
      ),
    );
    blockRow += blockRowCount;
    sourceOffset += length;
  }
  return chunks;
}
