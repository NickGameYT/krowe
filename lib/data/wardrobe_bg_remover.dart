import 'dart:math' as math;

import 'package:image/image.dart' as img;

/// Удаление фона (маска по краю + сглаживание альфы). Общий код для редактора и массового импорта.
class WardrobeBgRemover {
  WardrobeBgRemover._();

  static Future<img.Image> remove(img.Image src) async {
    final im = src.convert(numChannels: 4);
    final w = im.width;
    final h = im.height;
    if (w <= 1 || h <= 1) return im;

    final edgeSamples = <List<int>>[];
    const band = 7;
    void sample(int x, int y) {
      if (x >= 0 && x < w && y >= 0 && y < h) {
        final c = im.getPixel(x, y);
        edgeSamples.add([c.r.toInt(), c.g.toInt(), c.b.toInt()]);
      }
    }

    for (int x = 0; x < w; x++) {
      for (int t = 0; t < band && t < h; t++) {
        sample(x, t);
        sample(x, h - 1 - t);
      }
    }
    for (int y = 0; y < h; y++) {
      for (int t = 0; t < band && t < w; t++) {
        sample(t, y);
        sample(w - 1 - t, y);
      }
    }

    if (edgeSamples.isEmpty) return im;

    var bgR = 0, bgG = 0, bgB = 0;
    for (final s in edgeSamples) {
      bgR += s[0];
      bgG += s[1];
      bgB += s[2];
    }
    final n = edgeSamples.length;
    bgR ~/= n;
    bgG ~/= n;
    bgB ~/= n;

    var varSum = 0.0;
    for (final s in edgeSamples) {
      final dr = s[0] - bgR;
      final dg = s[1] - bgG;
      final db = s[2] - bgB;
      varSum += dr * dr + dg * dg + db * db;
    }
    final variance = varSum / n;
    final threshold = (38 + math.sqrt(variance) * 0.48).clamp(28.0, 62.0);
    final thr2 = threshold * threshold * 3;

    final visited = List<bool>.filled(w * h, false);
    final qx = <int>[];
    final qy = <int>[];

    void push(int x, int y) {
      if (x < 0 || y < 0 || x >= w || y >= h) return;
      final idx = y * w + x;
      if (visited[idx]) return;
      visited[idx] = true;
      qx.add(x);
      qy.add(y);
    }

    for (int x = 0; x < w; x++) {
      push(x, 0);
      push(x, h - 1);
    }
    for (int y = 0; y < h; y++) {
      push(0, y);
      push(w - 1, y);
    }

    // Дополнительные точки старта BFS: фон в «дырах» (сумка, рукава), недостижимый только с края кадра.
    void maybeInteriorSeed(int x, int y) {
      if (x < 0 || y < 0 || x >= w || y >= h) return;
      final c = im.getPixel(x, y);
      final dr = c.r.toInt() - bgR;
      final dg = c.g.toInt() - bgG;
      final db = c.b.toInt() - bgB;
      final dist2 = dr * dr + dg * dg + db * db;
      if (dist2 <= thr2) push(x, y);
    }

    maybeInteriorSeed(w ~/ 2, h ~/ 2);
    maybeInteriorSeed(w ~/ 4, h ~/ 2);
    maybeInteriorSeed(3 * w ~/ 4, h ~/ 2);
    maybeInteriorSeed(w ~/ 2, h ~/ 4);
    maybeInteriorSeed(w ~/ 2, 3 * h ~/ 4);

    var head = 0;
    while (head < qx.length) {
      final x = qx[head];
      final y = qy[head];
      head++;
      final c = im.getPixel(x, y);
      final dr = c.r.toInt() - bgR;
      final dg = c.g.toInt() - bgG;
      final db = c.b.toInt() - bgB;
      final dist2 = dr * dr + dg * dg + db * db;
      if (dist2 <= thr2) {
        im.setPixelRgba(x, y, c.r.toInt(), c.g.toInt(), c.b.toInt(), 0);
        push(x + 1, y);
        push(x - 1, y);
        push(x, y + 1);
        push(x, y - 1);
      }
    }

    _featherAlphaChannel(im);
    return im;
  }

  static void _featherAlphaChannel(img.Image im) {
    final w = im.width;
    final h = im.height;
    final a0 = List.generate(h, (y) => List<int>.generate(w, (x) {
          return im.getPixel(x, y).a.toInt();
        }));

    List<List<int>> boxBlur(List<List<int>> src) {
      final out = List.generate(h, (y) => List<int>.filled(w, 0));
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          var sum = 0;
          var cnt = 0;
          for (var dy = -1; dy <= 1; dy++) {
            for (var dx = -1; dx <= 1; dx++) {
              final nx = x + dx;
              final ny = y + dy;
              if (nx >= 0 && nx < w && ny >= 0 && ny < h) {
                sum += src[ny][nx];
                cnt++;
              }
            }
          }
          out[y][x] = sum ~/ cnt;
        }
      }
      return out;
    }

    // Два прохода вместо трёх — меньше «пережёванных» краёв и полупрозрачности по всей вещи.
    var blurred = boxBlur(a0);
    blurred = boxBlur(blurred);

    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final c = im.getPixel(x, y);
        im.setPixelRgba(
          x,
          y,
          c.r.toInt(),
          c.g.toInt(),
          c.b.toInt(),
          blurred[y][x].clamp(0, 255),
        );
      }
    }
  }
}
