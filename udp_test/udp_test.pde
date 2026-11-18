// Testværktøj til WiFi-forbindelsen til CyberPi (mBot2)
//
// Før I kører programmet:
//   1. Start udp_test_cyberpi.py eller udp_modtager_cyberpi.py på CyberPi.
//   2. Forbind computeren til CyberPi'ens netværk i WiFi-indstillingerne.
//      Computeren har ikke internet, mens den er forbundet til CyberPi.
//
// Taster:
//   r, g, b  -> sender "R", "G" eller "B"
//   x        -> sender en UGYLDIG besked ("X") for at teste fejlhåndtering
//   t        -> sender 20 beskeder hurtigt efter hinanden (gentagelsestest)
//
// Svar fra CyberPi (fx "OK:R") vises på skærmen og i konsollen.

import java.net.*;

DatagramSocket udp;
String CYBERPI_IP = "192.168.4.1";   // CyberPi'ens adresse i dens eget netværk
int UDP_PORT = 5005;                 // samme port som i CyberPi-programmet

ArrayList<String> log = new ArrayList<String>();
int sendt = 0;
int modtaget = 0;

void setup() {
  size(640, 400);
  try {
    udp = new DatagramSocket();
    udp.setSoTimeout(1);             // vent højst 1 ms på svar
  }
  catch (Exception e) {
    e.printStackTrace();
  }
  textSize(16);
}

void draw() {
  background(30);
  modtagSvar();
  fill(255, 140, 0);
  text("Sendt: " + sendt + "   Modtaget: " + modtaget, 20, 30);
  fill(220);
  text("Tast r/g/b = gyldig besked, x = ugyldig, t = 20 beskeder", 20, 55);
  for (int i = 0; i < log.size(); i++) {
    text(log.get(i), 20, 90 + i * 20);
  }
}

void keyPressed() {
  if (key == 'r') send("R");
  if (key == 'g') send("G");
  if (key == 'b') send("B");
  if (key == 'x') send("X");
  if (key == 't') {
    for (int i = 0; i < 20; i++) {
      send("R");
      delay(100);   // 100 ms pause mellem beskeder – prøv at ændre den
    }
  }
}

void send(String besked) {
  try {
    byte[] data = besked.getBytes("UTF-8");
    DatagramPacket pakke = new DatagramPacket(data, data.length, InetAddress.getByName(CYBERPI_IP), UDP_PORT);
    udp.send(pakke);
    sendt++;
    tilfoejLog(millis() + " ms  SENDT    " + besked);
  }
  catch (Exception e) {
    tilfoejLog(millis() + " ms  FEJL ved afsendelse. Er computeren på CyberPi'ens netværk?");
    e.printStackTrace();
  }
}

// Henter de svar, der er kommet siden sidst
void modtagSvar() {
  byte[] buffer = new byte[256];
  while (true) {
    DatagramPacket pakke = new DatagramPacket(buffer, buffer.length);
    try {
      udp.receive(pakke);
    }
    catch (Exception e) {
      return;                        // intet svar lige nu
    }
    String svar = new String(pakke.getData(), 0, pakke.getLength());
    modtaget++;
    tilfoejLog(millis() + " ms  MODTAGET " + trim(svar));
  }
}

void tilfoejLog(String s) {
  println(s);
  log.add(s);
  if (log.size() > 14) log.remove(0);   // vis kun de seneste 14 linjer
}
