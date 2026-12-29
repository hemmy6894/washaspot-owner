import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class AuthSkyline extends CustomPainter {
  const AuthSkyline(this.dark);
  final bool dark;
  @override
  void paint(Canvas c, Size size) {
    c.save();
    final scale = math.max(size.width / 393, size.height / 254);
    c.clipRect(Offset.zero & size);
    c.translate((size.width - 393 * scale) / 2, size.height - 254 * scale);
    c.scale(scale);
    final p = Paint();
    void fill(Path a, Color color) => c.drawPath(
      a,
      p
        ..shader = null
        ..style = PaintingStyle.fill
        ..color = color,
    );
    void line(
      double x,
      double y,
      double x2,
      double y2,
      Color col, [
      double w = 1,
    ]) => c.drawLine(
      Offset(x, y),
      Offset(x2, y2),
      p
        ..shader = null
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..color = col,
    );
    void rect(double x, double y, double w, double h, Color col) => c.drawRect(
      Rect.fromLTWH(x, y, w, h),
      p
        ..shader = null
        ..style = PaintingStyle.fill
        ..color = col,
    );
    void circle(double x, double y, double r, Color color) => c.drawCircle(
      Offset(x, y),
      r,
      p
        ..shader = null
        ..style = PaintingStyle.fill
        ..color = color,
    );
    const deep = Color(0xff00453f);
    const light = Color(0xffbaf2dc);
    const near = Color(0xff00524e);
    final sky = dark
        ? [
            const Color(0xff10252c),
            const Color(0xff114344),
            const Color(0xff27877b),
          ]
        : [
            const Color(0xff003d3b),
            const Color(0xff00675e),
            const Color(0xff5cbba2),
          ];
    const frame = Rect.fromLTWH(0, 0, 393, 254);
    c.drawRect(
      frame,
      p
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: sky,
          stops: const [0, .54, 1],
        ).createShader(frame),
    );
    final r = math.Random(14);
    for (int i = 0; i < 3; i++) {
      final halo = Rect.fromCircle(
        center: const Offset(281, 133),
        radius: 52 + i * 28,
      );
      c.drawOval(
        halo,
        p
          ..shader = null
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = light.withAlpha(29 - i * 7),
      );
    }
    final disc = dark ? const Color(0xffc3f7ee) : const Color(0xffffdf9f);
    circle(281, 133, 32, disc);
    if (dark) {
      circle(270, 123, 29, const Color(0xff19635e));
      for (int j = 0; j < 25; j++) {
        circle(
          r.nextDouble() * 393,
          r.nextDouble() * 120,
          r.nextDouble() * .9,
          light.withAlpha(142),
        );
      }
    }
    for (final cloud in const [
      [125, 102, 30],
      [176, 76, 27],
      [238, 119, 27],
      [364, 82, 20],
      [313, 67, 20],
      [83, 135, 51],
      [12, 96, 30],
    ]) {
      final x = cloud[0].toDouble(),
          y = cloud[1].toDouble(),
          w = cloud[2].toDouble();
      line(x, y, x + w, y, light.withAlpha(72), 1.3);
      line(x + 8, y - 4, x + w * .82, y - 4, light.withAlpha(42), 1.0);
    }
    for (final a in const [
      Offset(215, 101),
      Offset(235, 93),
      Offset(245, 102),
    ]) {
      final x = a.dx, y = a.dy;
      c.drawPath(
        Path()
          ..moveTo(x - 4, y - 2)
          ..quadraticBezierTo(x - 1, y - 2, x, y + 1)
          ..quadraticBezierTo(x + 1, y - 2, x + 4, y - 3),
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = light.withAlpha(180),
      );
    }
    fill(
      Path()
        ..moveTo(0, 154)
        ..quadraticBezierTo(50, 142, 93, 159)
        ..quadraticBezierTo(112, 167, 171, 157)
        ..quadraticBezierTo(196, 148, 241, 158)
        ..lineTo(393, 151)
        ..lineTo(393, 195)
        ..lineTo(0, 195),
      const Color(0xff84c4ae).withAlpha(88),
    );
    for (int k = 0; k < 2; k++) {
      for (double x = 0; x < 393;) {
        final h = 10 + r.nextDouble() * (x > 166 ? 37 : 17);
        final w = 4 + r.nextDouble() * 10;
        rect(
          x,
          182 - h,
          w,
          h,
          k == 0 ? const Color(0xff5cae9b) : const Color(0xff318d80),
        );
        x += w + r.nextDouble() * 4;
      }
    }
    void tower(double x, double y, double w, Color col, int style) {
      rect(x, y, w, 183 - y, col);
      if (style == 0) {
        rect(x + 2, y - 3, w - 4, 4, col);
        line(x + w * .55, y, x + w * .55, y - 10, col, 1.2);
      } else if (style == 1) {
        fill(
          Path()
            ..moveTo(x, y)
            ..lineTo(x + w, y - 6)
            ..lineTo(x + w, y + 1)
            ..lineTo(x, y + 1),
          col,
        );
      } else {
        rect(x + 3, y - 6, w - 6, 8, col);
        rect(x + 5, y - 9, w - 10, 5, col);
      }
      rect(x + w * .73, y, w * .27, 182 - y, deep.withAlpha(90));
      for (double cy = y + 4; cy < 177; cy += 5) {
        if (style == 1) {
          line(x + 2, cy, x + w - 3, cy, light.withAlpha(90), .9);
        } else {
          for (double cx = x + 3; cx < x + w - 2; cx += 4) {
            rect(
              cx,
              cy,
              1.5,
              2,
              r.nextDouble() > .82 ? disc.withAlpha(166) : light.withAlpha(64),
            );
          }
        }
      }
    }

    tower(177, 144, 14, const Color(0xff127568), 0);
    tower(192, 132, 19, const Color(0xff106a60), 1);
    tower(224, 125, 14, near, 0);
    tower(240, 121, 13, near, 0);
    tower(305, 142, 28, const Color(0xff127568), 0);
    tower(326, 108, 18, const Color(0xff176d66), 1);
    tower(347, 93, 19, near, 2);
    line(356, 88, 356, 70, near, 1.4);
    tower(365, 126, 18, near, 0);
    tower(382, 116, 19, const Color(0xff0a665d), 1);
    for (double x = 140; x < 393;) {
      final h = 7 + r.nextDouble() * 18;
      rect(x, 184 - h, 11, h, near);
      x += 9;
    }
    for (double x = 0; x < 394; x += 3) {
      circle(x, 182 - r.nextDouble() * 2, r.nextDouble() * 3 + 1, deep);
    }
    rect(0, 182, 393, 4, deep);
    final sea = const Rect.fromLTWH(0, 185, 393, 73);
    c.drawRect(
      sea,
      p
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff32998b), Color(0xff005b56)],
        ).createShader(sea),
    );
    for (int n = 0; n < 102; n++) {
      final x = r.nextDouble() * 395, y = 186 + r.nextDouble() * 54;
      line(
        x,
        y,
        x + r.nextDouble() * 20,
        y,
        (n % 3 == 0 ? deep : light).withAlpha(70),
        r.nextDouble() * 1.2 + .35,
      );
    }
    for (int n = 0; n < 15; n++) {
      final x = 264 + r.nextDouble() * 30, y = 186 + r.nextDouble() * 29;
      line(x, y, x + r.nextDouble() * 14, y, disc.withAlpha(150), 1.15);
    }
    // The bridge curves across the foreground.
    for (final m in const [
      [65, 106, 5],
      [154, 136, 3],
    ]) {
      final x = m.first.toDouble(),
          y = m[1].toDouble(),
          w = m.last.toDouble(),
          deck = 166 + x * .086;
      for (final side in [-1, 1]) {
        for (int n = 1; n <= 6; n++) {
          final end = x + side * n * (x == 65 ? 9.5 : 6.2);
          line(
            x,
            y + 4 + (6 - n) * 3.25,
            end,
            166 + end * .086,
            light.withAlpha(164),
            .92,
          );
        }
      }
      rect(x - w / 2, y, w, deck - y + 23, deep);
      rect(x - w / 2, y, 1, deck - y, light.withAlpha(164));
      line(x - 3, deck + 7, x - 8, deck + 22, deep, 2.8);
      line(x + 3, deck + 7, x + 8, deck + 22, deep, 2.8);
      rect(x - 10, deck + 20, 20, 3, deep);
    }
    for (int i = 0; i < 11; i++) {
      final x = i * 18.0;
      line(x, 166 + x * .086, x, 162 + x * .086, deep, 1);
      line(x, 162 + x * .086, x + 2, 162 + x * .086, deep, 1);
    }
    line(0, 167, 202, 184, deep, 5);
    line(0, 164, 202, 181, const Color(0xff89cfbb), 1);
    for (double x = 0; x < 35; x += 7) {
      rect(x, 166, 5, 26, deep);
    }
    fill(
      Path()
        ..moveTo(0, 183)
        ..lineTo(42, 195)
        ..lineTo(65, 209)
        ..lineTo(0, 222),
      deep,
    );
    // A small dhow at anchor.
    fill(
      Path()
        ..moveTo(229, 201)
        ..lineTo(255, 201)
        ..lineTo(249, 205)
        ..lineTo(234, 205),
      deep,
    );
    line(242, 200, 242, 184, deep, 1);
    fill(
      Path()
        ..moveTo(241, 185)
        ..quadraticBezierTo(239, 192, 232, 199)
        ..lineTo(241, 199),
      const Color(0xffd9f9e8),
    );
    fill(
      Path()
        ..moveTo(244, 188)
        ..lineTo(251, 199)
        ..lineTo(244, 199),
      const Color(0xffabdcca),
    );
    if (dark) rect(0, 80, 393, 175, const Color(0x22203944));
    c.restore();
  }

  @override
  bool shouldRepaint(AuthSkyline oldDelegate) => oldDelegate.dark != dark;
}
