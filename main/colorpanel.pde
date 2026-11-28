// The block brush's colour picker, shown under the block button (clicking the button
// opens and closes it). It holds the brush colour as hue, saturation and brightness:
//   the wheel picks hue (around) and saturation (out from the centre),
//   the bar under it picks brightness,
//   the swatches set a ready-made colour.
// With the select tool, a change also recolours the selected blocks (see Editor.colorChanged).

final float CW_W = 200, CW_PAD = 12, CW_TITLE_H = 22;
final float CW_R = 70;                       // wheel radius
final float CW_BAR_H = 12, CW_SWATCH = 18;   // brightness bar height, swatch size
// The first two are the old platform and cube colours (PLATFORM_COLOR and CUBE_COLOR,
// written out as this tab comes before the one that defines them)
final color[] CW_SWATCHES = {
  #5A96F0, #F07878, #78D278, #F0D25A, #F0A05A, #A078F0, #DCDCE6, #5A5A6E,
};

final int CW_NONE = 0, CW_WHEEL = 1, CW_BAR = 2;

class ColorPanel {
  float x, y;  // top-left, placed by the editor
  float hue, sat, bri;
  color picked;  // exactly what was set, so a swatch is not shifted by the round trip through HSB
  int dragging = CW_NONE;
  PImage wheel;  // the wheel at full brightness; tinted darker to show other brightnesses

  ColorPanel() {
    setColor(PLATFORM_COLOR);
  }

  // the colour

  color current() {
    return picked;
  }

  void setColor(color c) {
    picked = 0xFF000000 | c;
    float[] hsb = java.awt.Color.RGBtoHSB((c >> 16) & 0xFF, (c >> 8) & 0xFF, c & 0xFF, null);
    if (hsb[1] > 0) hue = hsb[0];  // a grey has no hue: keep the old one, so the bar keeps its tint
    sat = hsb[1];
    bri = hsb[2];
  }

  // layout

  float h() { return swatchY() + CW_SWATCH + CW_PAD - y; }
  float wheelCX() { return x + CW_W / 2; }
  float wheelCY() { return y + CW_PAD + CW_TITLE_H + 4 + CW_R; }
  float barX() { return x + CW_PAD; }
  float barW() { return CW_W - CW_PAD * 2; }
  float barY() { return wheelCY() + CW_R + 14; }
  float swatchY() { return barY() + CW_BAR_H + 14; }
  float swatchX(int i) {
    float gap = (barW() - CW_SWATCHES.length * CW_SWATCH) / (CW_SWATCHES.length - 1);
    return barX() + i * (CW_SWATCH + gap);
  }

  boolean over(float mx, float my) {
    return mx >= x && mx < x + CW_W && my >= y && my < y + h();
  }

  boolean overWheel(float mx, float my) {
    return dist(mx, my, wheelCX(), wheelCY()) <= CW_R + 4;
  }

  boolean overBar(float mx, float my) {
    return mx >= barX() - 6 && mx < barX() + barW() + 6 && abs(my - (barY() + CW_BAR_H / 2)) < CW_BAR_H;
  }

  int swatchAt(float mx, float my) {
    for (int i = 0; i < CW_SWATCHES.length; i++) {
      if (mx >= swatchX(i) && mx < swatchX(i) + CW_SWATCH && my >= swatchY() && my < swatchY() + CW_SWATCH) return i;
    }
    return -1;
  }

  // input. Each returns true if the colour changed.

  boolean mousePressed() {
    if (overWheel(mouseX, mouseY)) {
      dragging = CW_WHEEL;
      return mouseDragged();
    }
    if (overBar(mouseX, mouseY)) {
      dragging = CW_BAR;
      return mouseDragged();
    }
    int s = swatchAt(mouseX, mouseY);
    if (s >= 0) {
      setColor(CW_SWATCHES[s]);
      return true;
    }
    return false;
  }

  boolean mouseDragged() {
    if (dragging == CW_WHEEL) {
      float dx = mouseX - wheelCX(), dy = mouseY - wheelCY();
      hue = (atan2(dy, dx) / TWO_PI + 1) % 1;
      sat = min(1, sqrt(dx * dx + dy * dy) / CW_R);  // outside the rim stays on the rim
    } else if (dragging == CW_BAR) {
      bri = constrain((mouseX - barX()) / barW(), 0, 1);
    } else {
      return false;
    }
    picked = java.awt.Color.HSBtoRGB(hue, sat, bri);  // comes back opaque
    return true;
  }

  void mouseReleased() {
    dragging = CW_NONE;
  }

  // drawing

  // Hue around, saturation outward, at full brightness. The rim's alpha fades over
  // a pixel so the edge is smooth.
  PImage makeWheel() {
    int size = ceil(CW_R * 2) + 2;
    float c = size / 2.0;
    PImage img = createImage(size, size, ARGB);
    img.loadPixels();
    for (int py = 0; py < size; py++) {
      for (int px = 0; px < size; px++) {
        float dx = px + 0.5 - c, dy = py + 0.5 - c;
        float r = sqrt(dx * dx + dy * dy);
        float a = constrain(CW_R + 0.5 - r, 0, 1);
        int rgb = java.awt.Color.HSBtoRGB((atan2(dy, dx) / TWO_PI + 1) % 1, min(1, r / CW_R), 1) & 0xFFFFFF;
        img.pixels[py * size + px] = ((int) (a * 255) << 24) | rgb;
      }
    }
    img.updatePixels();
    return img;
  }

  void display() {
    if (wheel == null) wheel = makeWheel();
    color cur = current();

    noStroke();
    fill(0, 190);
    rect(x, y, CW_W, h(), 8);

    // title, and the colour as hex beside a sample of it
    textAlign(LEFT, CENTER);
    textSize(14);
    fill(255);
    float ty = y + CW_PAD + CW_TITLE_H / 2 - 2;
    text("Block colour", x + CW_PAD, ty);
    textSize(12);
    textAlign(RIGHT, CENTER);
    fill(190);
    text(hexColor(cur), x + CW_W - CW_PAD - 20, ty);
    fill(cur);
    stroke(255, 120);
    strokeWeight(1);
    rect(x + CW_W - CW_PAD - 14, ty - 7, 14, 14, 3);

    // the wheel, darkened to the brightness, with a ring where the colour is
    imageMode(CENTER);
    tint(bri * 255);
    image(wheel, wheelCX(), wheelCY());
    noTint();
    imageMode(CORNER);
    float a = hue * TWO_PI;
    float mx = wheelCX() + cos(a) * sat * CW_R, my = wheelCY() + sin(a) * sat * CW_R;
    noFill();
    stroke(0, 160);
    strokeWeight(4);
    circle(mx, my, 12);
    stroke(255);
    strokeWeight(2);
    circle(mx, my, 12);

    // brightness: black to the colour at full brightness
    noStroke();
    beginShape(QUADS);
    fill(0);
    vertex(barX(), barY());
    fill(java.awt.Color.HSBtoRGB(hue, sat, 1));
    vertex(barX() + barW(), barY());
    vertex(barX() + barW(), barY() + CW_BAR_H);
    fill(0);
    vertex(barX(), barY() + CW_BAR_H);
    endShape();
    boolean hot = dragging == CW_BAR || (dragging == CW_NONE && overBar(mouseX, mouseY));
    float kx = barX() + bri * barW(), ky = barY() + CW_BAR_H / 2;
    fill(cur);
    stroke(hot ? color(255, 220, 120) : color(255));
    strokeWeight(2);
    circle(kx, ky, hot ? 18 : 15);

    // swatches; the one matching the colour is ringed
    int hover = swatchAt(mouseX, mouseY);
    for (int i = 0; i < CW_SWATCHES.length; i++) {
      boolean same = (CW_SWATCHES[i] & 0xFFFFFF) == (cur & 0xFFFFFF);
      fill(CW_SWATCHES[i]);
      stroke(same ? color(255, 200, 60) : i == hover ? color(255) : color(255, 60));
      strokeWeight(same ? 2 : 1);
      rect(swatchX(i), swatchY(), CW_SWATCH, CW_SWATCH, 4);
    }
  }
}
