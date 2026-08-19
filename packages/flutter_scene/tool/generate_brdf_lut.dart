import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const int _size = 64;
const int _sampleCount = 1024;
final ByteData _float32 = ByteData(4);

void main() {
  final ByteData output = ByteData(_size * _size * 4 * 2);
  for (var y = 0; y < _size; y++) {
    final double roughness = (y + 0.5) / _size;
    for (var x = 0; x < _size; x++) {
      final double nDotV = (x + 0.5) / _size;
      final (double, double) integrated = _integrateBrdf(
        nDotV,
        roughness,
        _sampleCount,
      );
      final int offset = (y * _size + x) * 8;
      output
        ..setUint16(offset, _floatToHalf(integrated.$1), Endian.little)
        ..setUint16(offset + 2, _floatToHalf(integrated.$2), Endian.little)
        ..setUint16(offset + 4, 0, Endian.little)
        ..setUint16(offset + 6, 0x3C00, Endian.little);
    }
  }

  final File destination = File.fromUri(
    Platform.script.resolve('../assets/brdf_lut_rgba16f.bin'),
  );
  destination.writeAsBytesSync(output.buffer.asUint8List(), flush: true);
  stdout.writeln('Wrote ${output.lengthInBytes} bytes to ${destination.path}');
}

(double, double) _integrateBrdf(double nDotV, double roughness, int samples) {
  final double vx = math.sqrt((1.0 - nDotV * nDotV).clamp(0.0, 1.0));
  final double vz = nDotV;
  final double alpha = roughness * roughness;
  final double a2m1 = alpha * alpha - 1.0;
  final double k = alpha / 2.0;
  var scale = 0.0;
  var bias = 0.0;

  for (var i = 0; i < samples; i++) {
    final double xi1 = i / samples;
    final double xi2 = _radicalInverseVdC(i);
    final double phi = 2.0 * math.pi * xi1;
    final double cosTheta = math.sqrt(
      ((1.0 - xi2) / (1.0 + a2m1 * xi2)).clamp(0.0, 1.0),
    );
    final double sinTheta = math.sqrt(
      (1.0 - cosTheta * cosTheta).clamp(0.0, 1.0),
    );
    final double hx = math.cos(phi) * sinTheta;
    final double hz = cosTheta;
    final double vDotH = vx * hx + vz * hz;
    final double nDotL = 2.0 * vDotH * hz - vz;
    if (nDotL <= 0.0) {
      continue;
    }
    final double vDotHClamped = math.max(0.0, vDotH);
    final double geometry = _gSmith(nDotV, nDotL, k);
    final double visibility = geometry * vDotHClamped / (hz * nDotV);
    final double fresnel = _pow5(1.0 - vDotHClamped);
    scale += (1.0 - fresnel) * visibility;
    bias += fresnel * visibility;
  }

  return (scale / samples, bias / samples);
}

double _gSmith(double nDotV, double nDotL, double k) {
  double schlick(double value) => value / (value * (1.0 - k) + k);
  return schlick(nDotV) * schlick(nDotL);
}

double _pow5(double value) {
  final double squared = value * value;
  return squared * squared * value;
}

double _radicalInverseVdC(int value) {
  var bits = value & 0xFFFFFFFF;
  bits = ((bits << 16) | (bits >> 16)) & 0xFFFFFFFF;
  bits = (((bits & 0x55555555) << 1) | ((bits & 0xAAAAAAAA) >> 1)) & 0xFFFFFFFF;
  bits = (((bits & 0x33333333) << 2) | ((bits & 0xCCCCCCCC) >> 2)) & 0xFFFFFFFF;
  bits = (((bits & 0x0F0F0F0F) << 4) | ((bits & 0xF0F0F0F0) >> 4)) & 0xFFFFFFFF;
  bits = (((bits & 0x00FF00FF) << 8) | ((bits & 0xFF00FF00) >> 8)) & 0xFFFFFFFF;
  return bits * 2.3283064365386963e-10;
}

int _floatToHalf(double value) {
  _float32.setFloat32(0, value, Endian.little);
  final int bits = _float32.getUint32(0, Endian.little);
  final int sign = (bits >> 16) & 0x8000;
  final int exponent = (bits >> 23) & 0xFF;
  var mantissa = bits & 0x7FFFFF;

  if (exponent == 0xFF) {
    return sign | 0x7C00 | (mantissa != 0 ? 0x200 : 0);
  }
  final int halfExponent = exponent - 127 + 15;
  if (halfExponent >= 0x1F) {
    return sign | 0x7C00;
  }
  if (halfExponent <= 0) {
    if (halfExponent < -10) {
      return sign;
    }
    mantissa |= 0x800000;
    final int shift = 14 - halfExponent;
    var half = mantissa >> shift;
    if ((mantissa >> (shift - 1)) & 1 != 0) {
      half += 1;
    }
    return sign | half;
  }
  var half = (halfExponent << 10) | (mantissa >> 13);
  if ((mantissa & 0x1000) != 0) {
    half += 1;
  }
  return sign | half;
}
