// Covers Scene.drawsDisplayColors: the pixels are what the materials wrote,
// no pass runs after the scene pass, a linear RenderTexture keeps its values
// without its copy, and a scene that does not opt in renders as before.

@TestOn('vm')
library;

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_scene/scene.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';

import 'support/gpu_available.dart';

const int _size = 32;

// A box in one color that fills the view.
Scene _scene() => Scene()
  ..add(
    Node(
      mesh: Mesh(
        CuboidGeometry(Vector3(8, 8, 0.1)),
        UnlitMaterial()..baseColorFactor = Vector4(0.2, 0.4, 0.6, 1),
      ),
    ),
  );

RenderView _view({RenderTexture? target, AntiAliasingMode? mode}) => RenderView(
  camera: PerspectiveCamera(position: Vector3(0, 0, 3)),
  target: target,
  antiAliasingMode: mode,
);

// The first pixel of the middle row that [scene] puts on a canvas.
Future<List<int>> _middle(Scene scene, List<RenderView> views) async {
  final recorder = ui.PictureRecorder();
  scene.renderViews(
    views,
    ui.Canvas(recorder),
    region: ui.Rect.fromLTWH(0, 0, _size.toDouble(), _size.toDouble()),
    pixelRatio: 1.0,
  );
  final image = await recorder.endRecording().toImage(_size, _size);
  final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  image.dispose();
  return bytes.buffer.asUint8List().sublist(
    _size * (_size ~/ 2) * 4,
    _size * (_size ~/ 2) * 4 + 4,
  );
}

List<String> _passes(Scene scene, int viewIndex) => [
  for (final pass
      in scene.renderStats.latest!.views
          .singleWhere((view) => view.viewIndex == viewIndex)
          .passes)
    pass.name,
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final noGpu = gpuAvailable()
      ? null
      : 'Requires a GPU device: --enable-impeller --enable-flutter-gpu.';

  setUpAll(() async {
    if (noGpu != null) return;
    await Scene.initializeStaticResources();
    await Scene.preload();
  });

  test('is off by default, and the display chain runs', () async {
    final scene = _scene();
    addTearDown(scene.dispose);
    expect(scene.drawsDisplayColors, isFalse);
    final encoded = await _middle(scene, [_view()]);
    expect(encoded[0], greaterThan(70), reason: '0.2 is encoded for display');
    expect(_passes(scene, 0).last, 'ResolvePass');
  }, skip: noGpu);

  for (final mode in AntiAliasingMode.values) {
    test('shows the values the materials wrote, ${mode.name}', () async {
      final scene = _scene()
        ..drawsDisplayColors = true
        ..exposure = 4.0
        ..postProcess.bloom.enabled = true;
      addTearDown(scene.dispose);
      final shown = await _middle(scene, [_view(mode: mode)]);
      for (final (i, expected) in const [51, 102, 153, 255].indexed) {
        expect(shown[i], closeTo(expected, 1));
      }
      expect(_passes(scene, 0).last, 'ScenePass');
    }, skip: noGpu);
  }

  test('a linear texture keeps its values without the copy', () async {
    final pixels = <Uint8List>[];
    for (final direct in [false, true]) {
      final scene = _scene()..drawsDisplayColors = direct;
      final target = RenderTexture(
        width: _size,
        height: _size,
        linearColor: true,
      );
      addTearDown(scene.dispose);
      addTearDown(target.dispose);
      await _middle(scene, [
        _view(target: target, mode: AntiAliasingMode.msaa),
        _view(),
      ]);
      expect(_passes(scene, -1).contains('SceneColorBlitPass'), !direct);
      final image = target.texture!.asImage();
      final bytes = await image.toByteData(
        format: ui.ImageByteFormat.rawExtendedRgba128,
      );
      pixels.add(bytes!.buffer.asUint8List());
    }
    expect(pixels[1], pixels[0]);
  }, skip: noGpu);
}
