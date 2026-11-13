// Farvedetektion med webcam (uden OpenCV)
//
// Hvad programmet gør:
//  1. Viser webcam-billedet.
//  2. Tegner et kvadrat (måleområdet) midt i billedet.
//  3. Udregner gennemsnitsfarven af alle pixels i kvadratet.
//  4. Omregner til nuance (hue), mætning (saturation) og lysstyrke (brightness).
//  5. Afgør om farven er RØD, GRØN, BLÅ eller UKENDT.
//  6. Klik med musen i billedet for at få farveværdierne for én pixel
//     skrevet i konsollen (bruges til kalibrering).

import processing.video.*;

Capture cam;                  // variabel der holder kameraet

// Indstillinger, I må ændre
String KAMERA_NAVN = "USB Live camera"; // find USB-kameraet efter navn
int MAALE_STR     = 40;       // sidelængde på måleområdet i pixels

// Grænser for farvehjulet. Processing bruger her 0–255 for nuancen:
//   rød ligger omkring 0 og omkring 255, grøn omkring 85, blå omkring 170.
float ROED_UNDER = 28;
float ROED_OVER  = 198;

float GROEN_MIN  = 28;
float GROEN_MAX  = 103;

float BLAA_MIN   = 103;
float BLAA_MAX   = 198;

float MIN_MAETNING  = 80;
float MIN_LYSSTYRKE = 50;

void setup() {
  size(640, 480);
  String[] kameraer = Capture.list();
  if (kameraer.length == 0) {
    println("Ingen kameraer fundet.");
    exit();
    return;
  }
  println("Tilgængelige kameraer:");
  for (int i = 0; i < kameraer.length; i++) {
    println(i + ": " + kameraer[i]);
  }
  String valgtKamera = null;
  for (String navn : kameraer) {
    if (navn.trim().equalsIgnoreCase(KAMERA_NAVN.trim())) {
      valgtKamera = navn;
      break;
    }
  }
  if (valgtKamera == null) {
    println("Kameraet blev ikke fundet: " + KAMERA_NAVN);
    exit();
    return;
  }
  println("Valgt kamera: [" + valgtKamera + "]");
  cam = new CaptureMedKameranavn(this, width, height, valgtKamera);
  cam.start();
  textSize(18);
}

void draw() {
  if (cam == null) return;
  if (cam.available()) {
    cam.read();
  }
  image(cam, 0, 0);

  // Måleområdets øverste venstre hjørne (midt i billedet)
  int x0 = width/2 - MAALE_STR/2;
  int y0 = height/2 - MAALE_STR/2;

  // Find gennemsnitsfarven i måleområdet
  color gennemsnit = gennemsnitsFarve(x0, y0, MAALE_STR);

  // Omregn til nuance, mætning og lysstyrke (alle 0–255)
  float h = hue(gennemsnit);
  float s = saturation(gennemsnit);
  float b = brightness(gennemsnit);

  String farve = klassificer(h, s, b);

  // Tegn måleområdet
  noFill();
  stroke(255, 140, 0);
  strokeWeight(3);
  rect(x0, y0, MAALE_STR, MAALE_STR);

  // Vis resultatet
  fill(0, 160);
  noStroke();
  rect(0, 0, width, 70);
  fill(gennemsnit);
  rect(10, 10, 50, 50);
  fill(255);
  text("R " + int(red(gennemsnit)) + "  G " + int(green(gennemsnit)) + "  B " + int(blue(gennemsnit)), 75, 30);
  text("Nuance " + int(h) + "  Mætning " + int(s) + "  Lysstyrke " + int(b), 75, 55);
  text("Farve: " + farve, 450, 42);
}

// Returnerer gennemsnitsfarven i et kvadrat med øverste venstre hjørne (x0, y0)
color gennemsnitsFarve(int x0, int y0, int str) {
  cam.loadPixels();
  float sumR = 0, sumG = 0, sumB = 0;
  int antal = 0;
  for (int y = y0; y < y0 + str; y++) {          // løkke over rækker
    for (int x = x0; x < x0 + str; x++) {        // løkke over kolonner
      if (x < 0 || y < 0 || x >= cam.width || y >= cam.height) continue;
      color c = cam.pixels[y * cam.width + x];   // pixel nummer y*bredde + x
      sumR += red(c);
      sumG += green(c);
      sumB += blue(c);
      antal++;
    }
  }
  if (antal == 0) return color(0);
  return color(sumR / antal, sumG / antal, sumB / antal);
}

// Betingelser (if/else) afgør farven ud fra grænserne øverst
String klassificer(float h, float s, float b) {
  if (s < MIN_MAETNING || b < MIN_LYSSTYRKE) {
    return "UKENDT";
  }
  if (h < ROED_UNDER || h > ROED_OVER) {
    return "ROED";
  } else if (h >= GROEN_MIN && h <= GROEN_MAX) {
    return "GROEN";
  } else if (h >= BLAA_MIN && h <= BLAA_MAX) {
    return "BLAA";
  }
  return "UKENDT";
}

// Klik i billedet: skriv værdierne for den pixel, der klikkes på
void mousePressed() {
  if (cam == null) return;
  cam.loadPixels();
  if (mouseX < cam.width && mouseY < cam.height) {
    color c = cam.pixels[mouseY * cam.width + mouseX];
    println("x=" + mouseX + " y=" + mouseY +
            "  R=" + int(red(c)) + " G=" + int(green(c)) + " B=" + int(blue(c)) +
            "  nuance=" + int(hue(c)) + " mætning=" + int(saturation(c)) + " lysstyrke=" + int(brightness(c)));
  }
}

// Video-biblioteket fjerner mellemrum i starten/slutningen af kameranavnet.
// Gendan det præcise navn før bibliotekets opslag (USB-kameraet har et slutmellemrum).
class CaptureMedKameranavn extends Capture {
  CaptureMedKameranavn(PApplet app, int w, int h, String navn) {
    super(app, w, h, navn);
  }

  @Override
  protected void initDevicePipeline() {
    for (String navn : Capture.list()) {
      if (navn.trim().equals(device)) {
        device = navn;
        break;
      }
    }
    super.initDevicePipeline();

    // Kameraets native frekvens er 10000000/333333 fps, ikke præcis 30.
    // Behold billedstørrelsen, men lad kameraet vælge sin egen frekvens.
    for (org.freedesktop.gstreamer.Element element : pipeline.getElements()) {
      if (element.getFactory().getName().equals("capsfilter")) {
        element.set("caps", org.freedesktop.gstreamer.Caps.fromString(
          "video/x-raw, width=" + width + ", height=" + height));
      }
    }
  }
}
