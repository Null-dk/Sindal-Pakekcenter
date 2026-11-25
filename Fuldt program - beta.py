
import event
import cyberpi
import mbot2
import mbuild
import network
import socket
import time

# -----------------------------
# NETVAERK
# -----------------------------

NETVAERK = "Detvedjegikke"
ADGANGSKODE = "RiMeLiGhEmMeLiG"

UDP_PORT = 5005

# Udfyld med computerens IP-adresse
PC_IP = "192.168.4.2"
PC_PORT = 5006

# -----------------------------
# KOERSEL
# -----------------------------

FART = 30
FORSTAERKNING = 0.3
DREJE_FART = 40
VINKEL = 45

TAB_MAALINGER = 5
FUND_MAALINGER = 3

# -----------------------------
# TILSTANDE
# -----------------------------

START = 0
KOER_TIL_KAMERA = 1
VENT_FARVE = 2
KOER_HOVEDRUTE = 3
FIND_RUTE = 4
KOER_RUTE = 5
FAERDIG = 6

tilstand = START
destination = ""

tab_taeller = 0
fund_taeller = 0

udp = None
pc_adresse = (PC_IP, PC_PORT)


# -----------------------------
# MOTORER
# -----------------------------

def stop():
    mbot2.EM_stop("all")


def koer_ligeud():
    mbot2.drive_power(-FART, FART)


def foelg_linje():
    afvigelse = mbuild.quad_rgb_sensor.get_offset_track(1)

    ret = afvigelse * FORSTAERKNING

    venstre = FART + ret
    hoejre = FART - ret

    mbot2.drive_power(-venstre, hoejre)


# -----------------------------
# NETVAERK
# -----------------------------

def forbind_netvaerk():
    global udp

    ap = network.WLAN(network.AP_IF)
    ap.active(True)
    ap.config(
        essid=NETVAERK,
        authmode=3,
        password=ADGANGSKODE
    )

    udp = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    udp.bind(("0.0.0.0", UDP_PORT))
    udp.settimeout(0.01)

    cyberpi.console.println("UDP klar")


def send_besked(besked):
    udp.sendto(besked.encode("utf-8"), pc_adresse)
    cyberpi.console.println("Sendt: " + besked)


def modtag_farve():
    global destination
    global tilstand

    try:
        data, addr = udp.recvfrom(1024)
        besked = data.decode("utf-8").strip()

        if besked in ["R", "G", "B"]:
            destination = besked

            udp.sendto(
                ("OK:" + destination).encode("utf-8"),
                addr
            )

            cyberpi.console.println("Farve: " + destination)
            nulstil_taellere()
            tilstand = KOER_HOVEDRUTE

        else:
            udp.sendto(
                "FEJL:ukendt".encode("utf-8"),
                addr
            )

    except OSError:
        pass


# -----------------------------
# LINJEDETEKTION
# -----------------------------

def ser_linje():
    return mbuild.quad_rgb_sensor.is_line("any", 1)


def linje_slut():
    global tab_taeller

    if ser_linje():
        tab_taeller = 0
    else:
        tab_taeller += 1

    return tab_taeller >= TAB_MAALINGER


def linje_fundet():
    global fund_taeller

    if ser_linje():
        fund_taeller += 1
    else:
        fund_taeller = 0

    return fund_taeller >= FUND_MAALINGER


def nulstil_taellere():
    global tab_taeller, fund_taeller

    tab_taeller = 0
    fund_taeller = 0


# -----------------------------
# RUTEVALG
# -----------------------------

def vaelg_rute():
    global tilstand

    stop()
    time.sleep(0.3)

    if destination == "R":
        cyberpi.console.println("Venstre")
        mbot2.turn(-VINKEL, speed=DREJE_FART)

    elif destination == "B":
        cyberpi.console.println("Hoejre")
        mbot2.turn(VINKEL, speed=DREJE_FART)

    elif destination == "G":
        cyberpi.console.println("Ligeud")

    nulstil_taellere()
    tilstand = FIND_RUTE


# -----------------------------
# HOVEDPROGRAM
# -----------------------------

@event.start
def on_start():
    global tilstand

    stop()
    forbind_netvaerk()

    cyberpi.console.println("Tryk A for at starte")

    while True:

        if tilstand == KOER_TIL_KAMERA:

            if linje_slut():
                stop()
                nulstil_taellere()

                cyberpi.console.println("Ved kamera")
                send_besked("KLAR")

                tilstand = VENT_FARVE

            else:
                foelg_linje()


        elif tilstand == VENT_FARVE:

            stop()
            modtag_farve()


        elif tilstand == KOER_HOVEDRUTE:

            if linje_slut():
                stop()
                nulstil_taellere()
                vaelg_rute()

            else:
                foelg_linje()


        elif tilstand == FIND_RUTE:

            if linje_fundet():
                nulstil_taellere()
                tilstand = KOER_RUTE

                cyberpi.console.println("Linje fundet")

            else:
                koer_ligeud()


        elif tilstand == KOER_RUTE:

            if linje_slut():
                stop()
                nulstil_taellere()

                tilstand = FAERDIG
                cyberpi.console.println("Levering faerdig")

            else:
                foelg_linje()


        elif tilstand == FAERDIG:
            stop()

        time.sleep(0.02)


@event.is_press("a")
def start_bil():
    global tilstand

    if tilstand == START || tilstand == FAERDIG:
        nulstil_taellere()
        tilstand = KOER_TIL_KAMERA
        cyberpi.console.println("Starter bilen")


@event.is_press("b")
def stop_bil():
    global tilstand

    stop()
    tilstand = START
    cyberpi.console.println("Bilen stoppet")
