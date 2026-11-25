
import processing.video.*;
import java.net.*;

// =====================================
// KAMERAINDSTILLINGER
// =====================================

Capture cam;

int KAMERA_NR = 1;
int MAALE_STR = 40;

// Farvegraenser
float ROED_UNDER = 28;
float ROED_OVER = 198;

float GROEN_MIN = 28;
float GROEN_MAX = 103;

float BLAA_MIN = 103;
float BLAA_MAX = 198;

float MIN_MAETNING = 80;
float MIN_LYSSTYRKE = 50;

// =====================================
// UDP-INDSTILLINGER
// =====================================

// Processing lytter paa port 5006
DatagramSocket udp;
int PROCESSING_PORT = 5006;

// CyberPi modtager paa port 5005
String CYBERPI_IP = "192.168.4.1";
int CYBERPI_PORT = 5005;

int sendt = 0;
int modtaget = 0;

ArrayList<String> log = new ArrayList<String>();

// =====================================
// PROGRAMVARIABLER
// =====================================

String aktuelFarve = "UKENDT";

String afventetSvar = "";

boolean klarTilAtSende = false;


// =====================================
// SETUP
// =====================================

void setup() {

  size(640, 480);

  textSize(16);

  // Start kamera
  String[] kameraer = Capture.list();

  if (kameraer.length == 0) {

    println("Ingen kameraer fundet.");
    exit();
    return;

  }

  println("Tilgaengelige kameraer:");

  for (int i = 0; i < kameraer.length; i++) {
    println(i + ": " + kameraer[i]);
  }

  if (KAMERA_NR >= kameraer.length) {
    println("Forkert kameraindeks.");
    exit();
    return;
  }

  cam = new Capture(
    this,
    width,
    height,
    kameraer[KAMERA_NR]
  );

  cam.start();


  // Start UDP paa fast port 5006
  try {

    udp = new DatagramSocket(PROCESSING_PORT);

    udp.setSoTimeout(1);

    println("UDP-forbindelse klar.");
    println("Lytter paa port 5006.");
    println("Venter paa KLAR fra CyberPi...");

    tilfoejLog("UDP startet paa port 5006");

  }

  catch (Exception e) {

    println("Kunne ikke starte UDP.");
    e.printStackTrace();

  }

}


// =====================================
// DRAW
// =====================================

void draw() {

  // Opdater kamera
  if (cam.available()) {
    cam.read();
  }

  image(cam, 0, 0);

  // Beregn maaleomraade
  int x0 = width/2 - MAALE_STR/2;
  int y0 = height/2 - MAALE_STR/2;

  // Beregn gennemsnitsfarve
  color gennemsnit = gennemsnitsFarve(
    x0,
    y0,
    MAALE_STR
  );

  // Beregn HSB
  colorMode(HSB, 255);

  float h = hue(gennemsnit);
  float s = saturation(gennemsnit);
  float b = brightness(gennemsnit);

  // Bestem farve
  aktuelFarve = klassificer(h, s, b);

  colorMode(RGB, 255);


  // =====================================
  // SEND FARVE HVIS KLAR
  // =====================================

  if (klarTilAtSende && afventetSvar.equals("")) {

    if (aktuelFarve.equals("ROED")) {
      send("R");
    }

    else if (aktuelFarve.equals("GROEN")) {
      send("G");
    }

    else if (aktuelFarve.equals("BLAA")) {
      send("B");
    }
    else if (aktuelFarve.equals("UKENDT")) {
      pushStyle();
      textAlign(CENTER, CENTER);
      fill(255, 0, 0);
      textSize(50);
      text("FEJL: UKENDT FARVE!", width/2, height/2);
      popStyle();
    }

  }


  // =====================================
  // TEGN MALEOMRAADE
  // =====================================

  noFill();
  stroke(255, 140, 0);
  strokeWeight(3);

  rect(x0, y0, MAALE_STR, MAALE_STR);


  // =====================================
  // VIS INFORMATION
  // =====================================

  fill(0, 180);
  noStroke();

  rect(0, 0, width, 150);

  fill(gennemsnit);
  rect(10, 10, 50, 50);

  fill(255);

  text(
    "R " + int(red(gennemsnit)) +
    " G " + int(green(gennemsnit)) +
    " B " + int(blue(gennemsnit)),
    75,
    25
  );

  text(
    "Nuance: " + int(h) +
    " Maetning: " + int(s) +
    " Lysstyrke: " + int(b),
    75,
    50
  );

  text("Farve: " + aktuelFarve, 400, 30);

  text(
    "UDP sendt: " + sendt +
    " Modtaget: " + modtaget,
    400,
    55
  );


  // Status
  if (klarTilAtSende) {

    fill(0, 255, 0);

    text(
      "STATUS: KLAR TIL AF SENDER",
      10,
      115
    );

  }

  else {

    fill(255, 180, 0);

    if (!afventetSvar.equals("")) {

      text(
        "STATUS: VENTER PAA OK:" + afventetSvar,
        10,
        115
      );

    }

    else {

      text(
        "STATUS: VENTER PAA KLAR",
        10,
        115
      );

    }

  }


  // Modtag svar fra CyberPi
  modtagSvar();


  // =====================================
  // VIS LOG
  // =====================================

  fill(255);

  for (int i = 0; i < log.size(); i++) {

    text(
      log.get(i),
      10,
      175 + i * 20
    );

  }

}


// =====================================
// BEREGN GENNEMSNITSFARVE
// =====================================

color gennemsnitsFarve(
  int x0,
  int y0,
  int str
) {

  cam.loadPixels();

  float sumR = 0;
  float sumG = 0;
  float sumB = 0;

  int antal = 0;

  for (int y = y0; y < y0 + str; y++) {

    for (int x = x0; x < x0 + str; x++) {

      if (
        x < 0 ||
        y < 0 ||
        x >= cam.width ||
        y >= cam.height
      ) {
        continue;
      }

      color c = cam.pixels[y * cam.width + x];

      sumR += red(c);
      sumG += green(c);
      sumB += blue(c);

      antal++;

    }

  }

  if (antal == 0) {
    return color(0);
  }

  return color(
    sumR / antal,
    sumG / antal,
    sumB / antal
  );

}


// =====================================
// KLASSIFICER FARVE
// =====================================

String klassificer(
  float h,
  float s,
  float b
) {

  if (
    s < MIN_MAETNING ||
    b < MIN_LYSSTYRKE
  ) {

    return "UKENDT";

  }

  if (
    h < ROED_UNDER ||
    h > ROED_OVER
  ) {

    return "ROED";

  }

  else if (
    h >= GROEN_MIN &&
    h <= GROEN_MAX
  ) {

    return "GROEN";

  }

  else if (
    h >= BLAA_MIN &&
    h <= BLAA_MAX
  ) {

    return "BLAA";

  }

  return "UKENDT";

}


// =====================================
// SEND UDP-BESKED
// =====================================

void send(String besked) {

  if (udp == null) return;

  if (
    !klarTilAtSende ||
    !afventetSvar.equals("")
  ) {
    return;
  }

  try {

    byte[] data = besked.getBytes("UTF-8");

    DatagramPacket pakke = new DatagramPacket(
      data,
      data.length,
      InetAddress.getByName(CYBERPI_IP),
      CYBERPI_PORT
    );

    udp.send(pakke);

    sendt++;

    klarTilAtSende = false;

    afventetSvar = besked;

    tilfoejLog("SENDT: " + besked);

    tilfoejLog("Venter paa OK:" + besked);

  }

  catch (Exception e) {

    tilfoejLog("FEJL ved UDP-afsendelse.");

    e.printStackTrace();

  }

}


// =====================================
// MODTAG SVAR FRA CYBERPI
// =====================================

void modtagSvar() {

  if (udp == null) return;

  byte[] buffer = new byte[256];

  while (true) {

    DatagramPacket pakke = new DatagramPacket(
      buffer,
      buffer.length
    );

    try {

      udp.receive(pakke);

      String svar = new String(
        pakke.getData(),
        0,
        pakke.getLength(),
        "UTF-8"
      ).trim();

      modtaget++;

      tilfoejLog("MODTAGET: " + svar);


      // =================================
      // MODTAG KLAR
      // =================================

      if (svar.equals("KLAR")) {

        if (afventetSvar.equals("")) {

          klarTilAtSende = true;

          tilfoejLog(
            "KLAR MODTAGET - klar til farve"
          );

        }

        else {

          tilfoejLog(
            "KLAR IGNORERET - venter paa OK"
          );

        }

      }


      // =================================
      // KONTROLLER OK-SVAR
      // =================================

      else if (
        svar.equals("OK:R") ||
        svar.equals("OK:G") ||
        svar.equals("OK:B")
      ) {

        String bekraeftetFarve = svar.substring(3);

        if (
          bekraeftetFarve.equals(afventetSvar)
        ) {

          tilfoejLog("KORREKT SVAR MODTAGET!");

          afventetSvar = "";

          klarTilAtSende = false;

          tilfoejLog("Venter paa nyt KLAR");

        }

        else {

          tilfoejLog(
            "FORKERT OK-SVAR - IGNORERET"
          );

        }

      }

    }

    catch (SocketTimeoutException e) {

      return;

    }

    catch (Exception e) {

      println("UDP-modtagefejl: " + e.getMessage());

      return;

    }

  }

}


// =====================================
// LOG
// =====================================

void tilfoejLog(String tekst) {

  println(tekst);

  log.add(tekst);

  if (log.size() > 14) {
    log.remove(0);
  }

}


// =====================================
// MUSSEKLIK: KALIBRERING
// =====================================

void mousePressed() {

  if (cam == null) return;

  cam.loadPixels();

  if (
    mouseX < cam.width &&
    mouseY < cam.height
  ) {

    color c = cam.pixels[
      mouseY * cam.width + mouseX
    ];

    colorMode(HSB, 255);

    println(
      "x=" + mouseX +
      " y=" + mouseY +
      " R=" + int(red(c)) +
      " G=" + int(green(c)) +
      " B=" + int(blue(c)) +
      " Nuance=" + int(hue(c)) +
      " Maetning=" + int(saturation(c)) +
      " Lysstyrke=" + int(brightness(c))
    );

    colorMode(RGB, 255);

  }

}
