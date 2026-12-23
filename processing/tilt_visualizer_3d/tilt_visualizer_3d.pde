import processing.serial.*;

Serial myPort;
float targetRoll = 0, targetPitch = 0;
float smoothRoll = 0, smoothPitch = 0;
float smoothing = 0.25;
String statusMsg = "Waiting for Arduino data...";
int portIndex = 4;

// Axis direction multipliers (set to -1 to invert, +1 for normal)
float rollDir  = -1;
float pitchDir = -1;

// Proportionate hero dimensions (px) so board, axes, and rings read clearly
final float BOARD_W = 290; // X width
final float BOARD_H = 18;  // PCB thickness
final float BOARD_D = 205; // Z depth

// Projected 2D coordinates (computed during 3D pass, drawn in 2D pass)
float rollBadgeX, rollBadgeY;
boolean rollBadgeOk = false;
float pitchBadgeX, pitchBadgeY;
boolean pitchBadgeOk = false;

float xLblX, xLblY, yLblX, yLblY, zLblX, zLblY;

PFont hudFont;

void setup() {
  size(1080, 720, P3D);
  surface.setTitle("ADXL345 Live 3D Tilt Visualizer (SPI)");
  smooth(8);

  // Generous clipping planes so nothing vanishes when tilted
  perspective(PI / 3.0, width / (float) height, 10, 4000);

  hudFont = createFont("Consolas", 15, true);
  textFont(hudFont);

  String[] ports = Serial.list();
  printArray(ports);

  if (ports.length > 0) {
    int idx = constrain(portIndex, 0, ports.length - 1);
    if (idx != portIndex) {
      statusMsg = "Port index " + portIndex + " out of range; using [" + idx + "] " + ports[idx];
    }
    try {
      myPort = new Serial(this, ports[idx], 115200);
      myPort.bufferUntil('\n');
      statusMsg = "Connected to " + ports[idx] + " @ 115200 baud";
    } catch (Exception e) {
      statusMsg = "Serial open failed: " + e.getMessage();
    }
  } else {
    statusMsg = "No serial ports detected (preview mode)";
  }
}

void draw() {
  background(20, 24, 32);

  // Reset projection cleanly each frame so 2D overlay never corrupts 3D
  perspective(PI / 3.0, width / (float) height, 10, 4000);
  hint(ENABLE_DEPTH_TEST);

  ambientLight(85, 92, 105);
  directionalLight(255, 252, 244, -0.5, 0.75, -0.6);
  directionalLight(120, 165, 235, 0.65, -0.35, 0.7);

  smoothRoll  = lerp(smoothRoll, targetRoll, smoothing);
  smoothPitch = lerp(smoothPitch, targetPitch, smoothing);

  float dispRoll  = smoothRoll * rollDir;
  float dispPitch = smoothPitch * pitchDir;

  rollBadgeOk = false;
  pitchBadgeOk = false;

  // Subtle floor grid well below the board
  pushMatrix();
  translate(width / 2.0, height / 2.0 + 210, -260);
  rotateX(radians(76));
  drawGroundGrid(680, 50);
  popMatrix();

  // Main 3D board assembly (pulled slightly closer for strong presence)
  pushMatrix();
  translate(width / 2.0, height / 2.0 + 15, -190);
  rotateX(radians(-22));
  rotateY(radians(30));

  // Live sensor rotations — rings, ticks, and axes move WITH the board
  rotateZ(radians(dispRoll));
  rotateX(radians(dispPitch));

  drawADXL345Board();
  drawAxesAndProjectLabels(235, 195, 195);

  drawRollAngleRing(190, dispRoll);
  drawPitchAngleRing(168, dispPitch);

  popMatrix();

  // Single 2D overlay pass (no camera() or resetMatrix() calls)
  drawOverlay2D(smoothRoll, smoothPitch);
}

void drawOverlay2D(float rDeg, float pDeg) {
  hint(DISABLE_DEPTH_TEST);
  noLights();

  // Top-left compact status box
  fill(14, 18, 24, 225);
  stroke(65, 78, 98);
  strokeWeight(1);
  rectMode(CORNER);
  rect(16, 16, 330, 56, 8);

  fill(170, 220, 255);
  textAlign(LEFT, TOP);
  textSize(13);
  text(statusMsg, 28, 25);

  textSize(12);
  fill(255, 110, 110); text("X: Pitch", 28, 48);
  fill(95, 235, 255);  text("Y", 102, 48);
  fill(100, 255, 145); text("Z: Roll", 130, 48);

  // Axis letters projected from 3D tips
  textSize(18);
  textAlign(CENTER, CENTER);
  fill(255, 120, 120); text("X", xLblX, xLblY);
  fill(120, 240, 255); text("Y", yLblX, yLblY);
  fill(130, 255, 165); text("Z", zLblX, zLblY);

  // Live Roll badge on the moving ring
  if (rollBadgeOk) {
    drawScreenBadge(
      String.format("Roll %+.1f°", rDeg),
      constrain(rollBadgeX, 75, width - 75),
      constrain(rollBadgeY, 32, height - 32),
      color(100, 255, 145)
    );
  }

  // Live Pitch badge on the moving ring
  if (pitchBadgeOk) {
    drawScreenBadge(
      String.format("Pitch %+.1f°", pDeg),
      constrain(pitchBadgeX, 75, width - 75),
      constrain(pitchBadgeY, 32, height - 32),
      color(255, 120, 120)
    );
  }

  hint(ENABLE_DEPTH_TEST);
}

void drawScreenBadge(String label, float x, float y, color accent) {
  textSize(14);
  float w = textWidth(label) + 20;
  float h = 28;

  rectMode(CENTER);
  fill(14, 18, 24, 235);
  stroke(accent);
  strokeWeight(1.5);
  rect(x, y, w, h, 7);

  fill(accent);
  textAlign(CENTER, CENTER);
  text(label, x, y - 0.5);
}

void drawGroundGrid(float size, float step) {
  stroke(46, 54, 68);
  strokeWeight(1);
  float half = size / 2.0;
  for (float i = -half; i <= half; i += step) {
    line(i, -half, 0, i, half, 0);
    line(-half, i, 0, half, i, 0);
  }
}

void drawADXL345Board() {
  noStroke();

  // PCB base
  fill(24, 88, 196);
  box(BOARD_W, BOARD_H, BOARD_D);

  // Silkscreen border
  pushMatrix();
  translate(0, -BOARD_H / 2.0 - 0.5, 0);
  noFill();
  stroke(230, 240, 255, 180);
  strokeWeight(1.5);
  rectMode(CENTER);
  rotateX(HALF_PI);
  rect(0, 0, BOARD_W - 24, BOARD_D - 24, 10);
  popMatrix();

  // 4 corner mounting holes
  float mx = BOARD_W / 2.0 - 20;
  float mz = BOARD_D / 2.0 - 20;
  float[][] holes = {{-mx, -mz}, {mx, -mz}, {-mx, mz}, {mx, mz}};
  for (float[] h : holes) {
    pushMatrix();
    translate(h[0], 0, h[1]);
    rotateX(HALF_PI);
    noStroke();
    fill(230, 190, 58);
    ellipse(0, 0, 24, 24);
    fill(20, 24, 32);
    ellipse(0, 0, 12, 12);
    popMatrix();
  }

  // ADXL345 IC package (proportionate centerpiece)
  float icW = 56;
  float icH = 12;
  float icD = 56;
  pushMatrix();
  translate(12, -BOARD_H / 2.0 - icH / 2.0, 0);
  noStroke();
  fill(38, 42, 48);
  box(icW, icH, icD);

  // Pin-1 orientation dot
  translate(-18, -icH / 2.0 - 0.4, -18);
  fill(225, 230, 236);
  ellipse(0, 0, 7, 7);
  popMatrix();

  // SMD passives (decoupling caps + LDO)
  drawSMD(68, -BOARD_H / 2.0 - 5, -40, 18, 8, 12, color(165, 112, 58));
  drawSMD(68, -BOARD_H / 2.0 - 5, -16, 18, 8, 12, color(165, 112, 58));
  drawSMD(74, -BOARD_H / 2.0 - 6,  32, 26, 11, 22, color(52, 56, 64));

  // 8-pin SPI header strip along left edge
  String[] pinNames = {"VCC", "GND", "CS", "INT1", "INT2", "SDX", "SDO", "SCL"};
  float hx = -BOARD_W / 2.0 + 20;
  float startZ = -63;
  float stepZ = 18;

  pushMatrix();
  translate(hx, -BOARD_H / 2.0 - 9, 0);
  noStroke();
  fill(26, 28, 32);
  box(26, 18, 152);
  popMatrix();

  for (int i = 0; i < pinNames.length; i++) {
    float pz = startZ + i * stepZ;

    pushMatrix();
    translate(hx, -BOARD_H / 2.0 - 22, pz);
    noStroke();
    fill(238, 198, 58);
    box(7, 34, 7);
    popMatrix();

    pushMatrix();
    translate(hx + 28, -BOARD_H / 2.0 - 0.6, pz);
    rotateX(-HALF_PI);
    fill(238, 244, 252);
    textSize(10);
    textAlign(LEFT, CENTER);
    text(pinNames[i], 0, 0);
    popMatrix();
  }
}

void drawSMD(float x, float y, float z, float w, float h, float d, color c) {
  pushMatrix();
  translate(x, y, z);
  noStroke();
  fill(c);
  box(w, h, d);
  popMatrix();
}

void drawAxesAndProjectLabels(float xLen, float yLen, float zLen) {
  float yOff = -BOARD_H / 2.0;

  drawAxisArrow(0, yOff, 0, xLen, yOff, 0, color(255, 75, 75));
  drawAxisArrow(0, yOff, 0, 0, yOff, zLen, color(70, 225, 255));
  drawAxisArrow(0, yOff, 0, 0, yOff - zLen, 0, color(75, 255, 125));

  xLblX = screenX(xLen + 22, yOff, 0);
  xLblY = screenY(xLen + 22, yOff, 0);
  yLblX = screenX(0, yOff, zLen + 22);
  yLblY = screenY(0, yOff, zLen + 22);
  zLblX = screenX(0, yOff - zLen - 22, 0);
  zLblY = screenY(0, yOff - zLen - 22, 0);
}

void drawAxisArrow(float x1, float y1, float z1, float x2, float y2, float z2, color c) {
  stroke(c);
  strokeWeight(4);
  line(x1, y1, z1, x2, y2, z2);

  PVector dir = new PVector(x2 - x1, y2 - y1, z2 - z1);
  if (dir.mag() < 0.001) return;
  dir.normalize();

  PVector up = new PVector(0, 1, 0);
  PVector axis = up.cross(dir);
  float angle = acos(constrain(up.dot(dir), -1, 1));

  pushMatrix();
  translate(x2, y2, z2);
  if (axis.mag() > 0.0001) {
    axis.normalize();
    rotate(angle, axis.x, axis.y, axis.z);
  } else if (dir.y < 0) {
    rotateX(PI);
  }
  noStroke();
  fill(c);
  drawCone(9, 22, 14);
  popMatrix();
}

void drawCone(float r, float h, int sides) {
  beginShape(TRIANGLE_FAN);
  vertex(0, 0, 0);
  for (int i = 0; i <= sides; i++) {
    float a = TWO_PI * i / sides;
    vertex(cos(a) * r, -h, sin(a) * r);
  }
  endShape();
}

void drawRollAngleRing(float radius, float arcDeg) {
  pushMatrix();
  translate(0, -BOARD_H / 2.0, 0);

  noFill();
  stroke(75, 255, 125, 125);
  strokeWeight(2);
  ellipse(0, 0, radius * 2, radius * 2);

  for (int deg = 0; deg < 360; deg += 30) {
    float rad = radians(deg);
    float inner = (deg % 90 == 0) ? radius - 14 : radius - 7;
    stroke(75, 255, 125, (deg % 90 == 0) ? 230 : 135);
    strokeWeight((deg % 90 == 0) ? 2.5 : 1.2);
    line(cos(rad) * inner, sin(rad) * inner, 0, cos(rad) * radius, sin(rad) * radius, 0);
  }

  if (abs(arcDeg) > 0.5) {
    stroke(100, 255, 145);
    strokeWeight(5);
    float endA = radians(arcDeg);
    int steps = max(8, int(abs(arcDeg) / 4.0));
    beginShape(LINE_STRIP);
    for (int i = 0; i <= steps; i++) {
      float a = lerp(0, endA, i / (float) steps);
      vertex(cos(a) * radius, sin(a) * radius, 0);
    }
    endShape();
  }

  float tipA = radians(arcDeg);
  rollBadgeX = screenX(cos(tipA) * (radius + 26), sin(tipA) * (radius + 26), 0);
  rollBadgeY = screenY(cos(tipA) * (radius + 26), sin(tipA) * (radius + 26), 0);
  rollBadgeOk = true;

  popMatrix();
}

void drawPitchAngleRing(float radius, float arcDeg) {
  pushMatrix();
  translate(0, -BOARD_H / 2.0, 0);
  rotateY(HALF_PI);

  noFill();
  stroke(255, 85, 85, 125);
  strokeWeight(2);
  ellipse(0, 0, radius * 2, radius * 2);

  for (int deg = 0; deg < 360; deg += 30) {
    float rad = radians(deg);
    float inner = (deg % 90 == 0) ? radius - 14 : radius - 7;
    stroke(255, 85, 85, (deg % 90 == 0) ? 230 : 135);
    strokeWeight((deg % 90 == 0) ? 2.5 : 1.2);
    line(cos(rad) * inner, sin(rad) * inner, 0, cos(rad) * radius, sin(rad) * radius, 0);
  }

  if (abs(arcDeg) > 0.5) {
    stroke(255, 115, 115);
    strokeWeight(5);
    float endA = radians(arcDeg);
    int steps = max(8, int(abs(arcDeg) / 4.0));
    beginShape(LINE_STRIP);
    for (int i = 0; i <= steps; i++) {
      float a = lerp(0, endA, i / (float) steps);
      vertex(cos(a) * radius, sin(a) * radius, 0);
    }
    endShape();
  }

  float tipA = radians(arcDeg);
  pitchBadgeX = screenX(cos(tipA) * (radius + 26), sin(tipA) * (radius + 26), 0);
  pitchBadgeY = screenY(cos(tipA) * (radius + 26), sin(tipA) * (radius + 26), 0);
  pitchBadgeOk = true;

  popMatrix();
}

void serialEvent(Serial port) {
  String line = port.readStringUntil('\n');
  if (line == null) return;

  line = trim(line);
  if (line.startsWith("Error:")) {
    statusMsg = line;
    return;
  }

  String[] parts = split(line, ',');
  if (parts.length == 2) {
    float r = float(parts[0]);
    float p = float(parts[1]);
    if (!Float.isNaN(r) && !Float.isNaN(p)) {
      targetRoll = r;
      targetPitch = p;
      statusMsg = "Streaming live SPI angles";
    }
  }
}
