// Styr mBot2 fra Processing over WiFi
//
// Før I kører programmet:
//   1. Start mbot2_styring_cyberpi.py på CyberPi.
//   2. Forbind computeren til CyberPi'ens netværk i WiFi-indstillingerne.
//
// Taster:
//   F  -> sender "FREM"
//   S  -> sender "STOP"
// Programmet sender "HJERTESLAG" hvert 200. ms, så CyberPi ved, at
// Processing stadig kører. Luk programmet, og bilen stopper af sig selv.

import java.net.*;

DatagramSocket udp;
String cyberPiIP = "192.168.4.1";

int sidsteHjerteslag = 0;

void setup() {
  size(450, 200);

  try {
    udp = new DatagramSocket();
  }
  catch (Exception e) {
    e.printStackTrace();
  }
}

void draw() {
  background(240);
  fill(0);
  textSize(20);

  text("F = Fremad", 40, 80);
  text("S = Stop", 40, 120);

  // Send hjerteslag hvert 200. ms
  if (millis() - sidsteHjerteslag >= 200) {
    sendKommando("HJERTESLAG");
    sidsteHjerteslag = millis();
  }
}

void keyPressed() {
  if (key == 'f' || key == 'F') {
    sendKommando("FREM");
  }

  if (key == 's' || key == 'S') {
    sendKommando("STOP");
  }
}

void sendKommando(String kommando) {
  try {
    byte[] data = kommando.getBytes("UTF-8");

    DatagramPacket pakke = new DatagramPacket(
      data,
      data.length,
      InetAddress.getByName(cyberPiIP),
      5005
    );

    udp.send(pakke);
    println("Sendt: " + kommando);
  }
  catch (Exception e) {
    e.printStackTrace();
  }
}
