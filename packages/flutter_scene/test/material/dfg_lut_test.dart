import 'dart:typed_data';

import 'package:flutter_scene/src/material/dfg_lut.dart';
import 'package:flutter_test/flutter_test.dart';

ByteData _bytes(List<int> values) =>
    ByteData.sublistView(Uint8List.fromList(values));

void main() {
  test('composeBrdfLutAtlasBytes interleaves DFG and tile-major LTC rows', () {
    final dfg = List<int>.generate(32, (index) => index);
    final ltc = List<int>.generate(64, (index) => 100 + index);

    final atlas = Uint8List.sublistView(
      composeBrdfLutAtlasBytes(_bytes(dfg), size: 2, ltcHalfData: _bytes(ltc)),
    );

    expect(atlas, <int>[
      ...dfg.sublist(0, 16),
      ...ltc.sublist(0, 16),
      ...ltc.sublist(32, 48),
      ...dfg.sublist(16, 32),
      ...ltc.sublist(16, 32),
      ...ltc.sublist(48, 64),
    ]);
  });

  test('composeBrdfLutAtlasBytes validates both source tile sizes', () {
    expect(
      () => composeBrdfLutAtlasBytes(_bytes(<int>[0]), size: 2),
      throwsArgumentError,
    );
    expect(
      () => composeBrdfLutAtlasBytes(
        _bytes(List<int>.filled(32, 0)),
        size: 2,
        ltcHalfData: _bytes(<int>[0]),
      ),
      throwsArgumentError,
    );
  });
}
