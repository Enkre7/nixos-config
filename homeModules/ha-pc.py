"""Pont MQTT Home Assistant <-> PC : LED RGB (OpenRGB), écran (veille DPMS Hyprland) et écran du Kraken (CoolerDash/CoolerControl).

Les entités apparaissent seules dans Home Assistant (découverte MQTT) sous l'appareil « PC <hôte> » ; elles passent
indisponibles quand le PC est éteint ou en veille (message de dernière volonté). Réglages par variables d'environnement
(module homeModules/ha-pc.nix).
"""
import glob
import json
import os
import socket
import subprocess
import threading
import time

import paho.mqtt.client as mqtt

HOST = socket.gethostname()
BROKER = os.environ.get("HA_MQTT_HOST", "192.168.2.3")
USER = os.environ.get("HA_MQTT_USER", f"mqtt_{HOST}")
PASSWORD_FILE = os.path.expanduser(os.environ.get("HA_MQTT_PASSWORD_FILE", "~/.config/homeassistant/mqtt-" + HOST))
OPENRGB = ["openrgb", "--client", "127.0.0.1:" + os.environ.get("OPENRGB_PORT", "6743"), "--nodetect"]
STATE_FILE = os.path.expanduser("~/.local/state/ha-pc.json")
BASE = f"pc/{HOST}"
DEVICE = {"identifiers": [f"pc-{HOST}"], "name": f"PC {HOST}", "manufacturer": "NixOS", "model": "ha-pc"}

state = {"rgb": {"on": True, "color": [0, 255, 0], "brightness": 255}, "kraken": {"on": True}}
lock = threading.Lock()


def run(cmd, timeout=20):
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        if r.returncode:
            print("échec", cmd[0], r.stderr.strip()[-300:], flush=True)
        return r.returncode == 0, r.stdout
    except (OSError, subprocess.TimeoutExpired) as e:
        print("échec", cmd[0], e, flush=True)
        return False, ""


def save():
    os.makedirs(os.path.dirname(STATE_FILE), exist_ok=True)
    with open(STATE_FILE, "w") as f:
        json.dump(state, f)


# --- LED RGB (OpenRGB : RAM, carte mère, clavier et souris Razer) ---
def rgb_apply():
    s = state["rgb"]
    color = "000000"
    if s["on"]:
        color = "".join(f"{c:02X}" for c in s["color"])
    pct = max(1, round(s["brightness"] * 100 / 255)) if s["on"] else 0
    return run(OPENRGB + ["--mode", "static", "--color", color, "--brightness", str(pct)])[0]


# --- Écran (veille DPMS de Hyprland) ---
def hypr_env():
    env = dict(os.environ)
    run_dir = os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")
    sockets = sorted(glob.glob(f"{run_dir}/hypr/*/.socket.sock"), key=os.path.getmtime)
    if sockets:
        env["HYPRLAND_INSTANCE_SIGNATURE"] = os.path.basename(os.path.dirname(sockets[-1]))
    return env


def screen_on():
    try:
        r = subprocess.run(["hyprctl", "-j", "monitors"], capture_output=True, text=True, timeout=5, env=hypr_env())
        mons = json.loads(r.stdout)
        return any(m.get("dpmsStatus") for m in mons) if mons else None
    except (OSError, ValueError, subprocess.TimeoutExpired):
        return None


def screen_set(on):
    action = "on" if on else "off"
    subprocess.run(["hyprctl", "eval", f'hl.dispatch(hl.dsp.dpms({{ action = "{action}" }}))'],
                   capture_output=True, timeout=5, env=hypr_env())


# --- Écran LCD du Kraken ---
# CoolerDash (service système cc-plugin-coolerdash, configModules/coolerdash.nix) redessine l'écran toutes les 2,5 s
# par l'API de CoolerControl : tout autre réglage est écrasé dans la foulée. Éteindre = arrêter CoolerDash puis
# envoyer une image noire à luminosité 0 ; rallumer = relancer CoolerDash (sa luminosité vient de sa config).
# Démarrer/arrêter ce service sans mot de passe : règle polkit dans configModules/coolerdash.nix.
CC = os.environ.get("COOLERCONTROL_URL", "http://127.0.0.1:11987")
CC_TOKEN_FILE = os.path.expanduser(os.environ.get("COOLERCONTROL_TOKEN_FILE", "~/.config/coolercontrol/token"))
KRAKEN = os.environ.get("KRAKEN_UID", "8ed002dbd21ab359b02a7e48d0f9ba2db1809d6f5698aeb3b30283d1cbfd841f")
COOLERDASH = os.environ.get("COOLERDASH_UNIT", "cc-plugin-coolerdash.service")


def cc(method, path, body=None):
    import urllib.request
    with open(CC_TOKEN_FILE) as f:
        token = f.read().strip()
    req = urllib.request.Request(CC + path, method=method, data=json.dumps(body).encode() if body is not None else None,
                                 headers={"Authorization": f"Bearer {token}", "Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=10) as r:
        raw = r.read()
        return json.loads(raw) if raw.strip() else None


def kraken_ok():
    if not os.path.exists(CC_TOKEN_FILE):
        return False
    try:
        cc("GET", f"/devices/{KRAKEN}/settings")
        return True
    except Exception as e:  # noqa: BLE001
        print("CoolerControl injoignable :", e, flush=True)
        return False


BLACK_PNG = os.path.expanduser("~/.local/state/ha-pc-noir.png")


def _black_png():
    if not os.path.exists(BLACK_PNG):
        import struct
        import zlib
        raw = b"".join(b"\x00" + b"\x00\x00\x00" * 320 for _ in range(320))

        def chunk(t, d):
            return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
        os.makedirs(os.path.dirname(BLACK_PNG), exist_ok=True)
        with open(BLACK_PNG, "wb") as f:
            f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", 320, 320, 8, 2, 0, 0, 0))
                    + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b""))
    return BLACK_PNG


def cc_image(path, brightness, orientation=0):
    """Mode image avec un fichier (envoi multipart, comme l'interface de CoolerControl)."""
    import uuid
    import urllib.request
    with open(CC_TOKEN_FILE) as f:
        token = f.read().strip()
    b = uuid.uuid4().hex
    parts = []
    for k, v in (("mode", "image"), ("brightness", str(brightness)), ("orientation", str(orientation))):
        parts.append(f'--{b}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n'.encode())
    with open(path, "rb") as f:
        data = f.read()
    parts.append(f'--{b}\r\nContent-Disposition: form-data; name="images[]"; filename="image.png"\r\n'
                 f"Content-Type: image/png\r\n\r\n".encode() + data + b"\r\n")
    parts.append(f"--{b}--\r\n".encode())
    req = urllib.request.Request(f"{CC}/devices/{KRAKEN}/settings/lcd/lcd/images", method="PUT", data=b"".join(parts),
                                 headers={"Authorization": f"Bearer {token}",
                                          "Content-Type": f"multipart/form-data; boundary={b}"})
    urllib.request.urlopen(req, timeout=30).read()


def kraken_apply():
    try:
        if state["kraken"]["on"]:
            return run(["systemctl", "start", "--no-ask-password", COOLERDASH])[0]
        ok = run(["systemctl", "stop", "--no-ask-password", COOLERDASH])[0]
        time.sleep(1)  # CoolerDash peut afficher son image d'arrêt en partant : le noir passe après
        cc_image(_black_png(), 0)
        return ok
    except Exception as e:  # noqa: BLE001
        print("réglage LCD refusé :", e, flush=True)
        return False


def discovery(c, has_kraken):
    avail = {"availability_topic": f"{BASE}/dispo", "device": DEVICE}
    ents = {
        ("light", "led_rgb"): {"name": "LED RGB", "icon": "mdi:led-strip-variant", "schema": "json",
                               "supported_color_modes": ["rgb"], "brightness": True,
                               "command_topic": f"{BASE}/rgb/set", "state_topic": f"{BASE}/rgb"},
        ("light", "ecran"): {"name": "Écran", "icon": "mdi:monitor", "schema": "json", "supported_color_modes": ["onoff"],
                             "command_topic": f"{BASE}/ecran/set", "state_topic": f"{BASE}/ecran"},
        ("light", "kraken_lcd"): {"name": "Écran Kraken", "icon": "mdi:monitor-small", "schema": "json",
                                  "supported_color_modes": ["onoff"],
                                  "command_topic": f"{BASE}/kraken/set", "state_topic": f"{BASE}/kraken"},
    }
    for old in ("switch/{h}/ecran", "switch/{h}/tout"):  # anciennes entités (écran en interrupteur, bouton fusionné)
        c.publish(f"homeassistant/{old.format(h=HOST)}/config", "", retain=True)
    for (comp, oid), cfg in ents.items():
        topic = f"homeassistant/{comp}/{HOST}/{oid}/config"
        if oid == "kraken_lcd" and not has_kraken:
            c.publish(topic, "", retain=True)  # retire l'entité si le Kraken n'est pas joignable
            continue
        c.publish(topic, json.dumps({**cfg, **avail, "unique_id": f"{HOST}_{oid}"}), retain=True)


def publish_screen(c, on):
    c.publish(f"{BASE}/ecran", json.dumps({"state": "ON" if on else "OFF", "color_mode": "onoff"}), retain=True)


def publish_states(c):
    s = state["rgb"]
    c.publish(f"{BASE}/rgb", json.dumps({"state": "ON" if s["on"] else "OFF", "color_mode": "rgb",
                                         "brightness": s["brightness"],
                                         "color": dict(zip("rgb", s["color"]))}), retain=True)
    k = state["kraken"]
    c.publish(f"{BASE}/kraken", json.dumps({"state": "ON" if k["on"] else "OFF", "color_mode": "onoff"}), retain=True)


def on_message(c, _u, msg):
    topic, payload = msg.topic, msg.payload.decode(errors="replace")
    with lock:
        if topic.endswith("/ecran/set"):
            try:
                screen_set(json.loads(payload).get("state", "ON") == "ON")
            except (ValueError, AttributeError):
                screen_set(payload.upper() == "ON")
            time.sleep(1)
            on = screen_on()
            if on is not None:
                publish_screen(c, on)
            return
        try:
            cmd = json.loads(payload)
        except ValueError:
            return
        key = "rgb" if topic.endswith("/rgb/set") else "kraken" if topic.endswith("/kraken/set") else None
        if not key:
            return
        s = state[key]
        s["on"] = cmd.get("state", "ON") == "ON"
        if "brightness" in cmd:
            s["brightness"] = int(cmd["brightness"])
        if key == "rgb" and isinstance(cmd.get("color"), dict):
            s["color"] = [int(cmd["color"].get(k, 0)) for k in "rgb"]
        (rgb_apply if key == "rgb" else kraken_apply)()
        save()
        publish_states(c)


def main():
    try:
        with open(STATE_FILE) as f:
            state.update(json.load(f))
    except (OSError, ValueError):
        pass
    state.pop("kraken_saved", None)  # ancien format (image et luminosité gardées avant CoolerDash)
    for _ in range(30):  # OpenRGB peut démarrer après la session
        if run(OPENRGB + ["--list-devices"], timeout=10)[0]:
            break
        time.sleep(2)
    time.sleep(5)  # laisse openrgb-color appliquer la couleur de démarrage, puis réapplique l'état choisi dans HA
    rgb_apply()
    has_kraken = kraken_ok()
    if has_kraken:  # état choisi dans HA gardé d'un démarrage à l'autre (CoolerDash, lui, démarre toujours)
        kraken_apply()

    c = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2, f"ha-pc-{HOST}")
    with open(PASSWORD_FILE) as f:
        c.username_pw_set(USER, f.read().strip())
    c.will_set(f"{BASE}/dispo", "offline", retain=True)

    def on_connect(c, _u, _f, rc, _p):
        if rc.is_failure:
            print("connexion MQTT refusée :", rc, flush=True)
            return
        discovery(c, has_kraken)
        # après une sortie de veille, openrgb-color remet la couleur par défaut : on réapplique l'état choisi
        threading.Timer(10, lambda: (lock.acquire(), rgb_apply(), lock.release())).start()
        c.subscribe([(f"{BASE}/rgb/set", 1), (f"{BASE}/ecran/set", 1), (f"{BASE}/kraken/set", 1)])
        c.publish(f"{BASE}/dispo", "online", retain=True)
        publish_states(c)

    c.on_connect = on_connect
    c.on_message = on_message
    c.connect_async(BROKER, 1883, 30)
    c.loop_start()
    last = None
    while True:  # l'écran peut changer d'état sans HA (veille automatique, clavier)
        on = screen_on()
        if on is not None and on != last and c.is_connected():
            publish_screen(c, on)
            last = on
        time.sleep(5)


if __name__ == "__main__":
    main()
