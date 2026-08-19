import 'package:flutter_scene/src/texture/texture_upload_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('splits an rgba8 texture into bounded row bands', () {
    final chunks = planTextureUpload(
      width: 2048,
      height: 2048,
      blockWidth: 1,
      blockHeight: 1,
      bytesPerBlock: 4,
      maxChunkBytes: 256 * 1024,
    );

    expect(chunks, hasLength(64));
    expect(chunks.first.sourceOffsetInBytes, 0);
    expect(chunks.first.lengthInBytes, 256 * 1024);
    expect(chunks.first.y, 0);
    expect(chunks.first.height, 32);
    expect(chunks.last.y, 2016);
    expect(chunks.last.height, 32);
    expect(
      chunks.fold<int>(0, (int total, chunk) => total + chunk.lengthInBytes),
      2048 * 2048 * 4,
    );
  });

  test('keeps compressed uploads aligned to complete block rows', () {
    final chunks = planTextureUpload(
      width: 10,
      height: 10,
      blockWidth: 4,
      blockHeight: 4,
      bytesPerBlock: 16,
      maxChunkBytes: 96,
    );

    expect(chunks, hasLength(2));
    expect(chunks.first.lengthInBytes, 96);
    expect(chunks.first.y, 0);
    expect(chunks.first.height, 8);
    expect(chunks.last.sourceOffsetInBytes, 96);
    expect(chunks.last.lengthInBytes, 48);
    expect(chunks.last.y, 8);
    expect(chunks.last.height, 2);
  });

  test('allows one complete row to exceed the requested bound', () {
    final chunks = planTextureUpload(
      width: 2048,
      height: 2,
      blockWidth: 1,
      blockHeight: 1,
      bytesPerBlock: 4,
      maxChunkBytes: 1024,
    );

    expect(chunks, hasLength(2));
    expect(chunks.first.lengthInBytes, 8192);
    expect(chunks.last.sourceOffsetInBytes, 8192);
  });
}
