#!/usr/bin/env python3
"""Essaie un Ladybird au clavier, dans des sessions isolées et sans écran."""

import http.server
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import threading
import time
import urllib.parse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

PROFILE = "Ladybird/Profiles/default"
SETTINGS = {
    "firstRunComplete": True,
    "newTabPageURL": "about:newtab",
    "restorePreviousSession": True,
    "tabs": {"verticalTabsEnabled": True, "verticalTabsExpanded": True, "discardHiddenTabsAfterMinutes": 120},
}
PAGE = """<!doctype html><meta charset=utf-8><title>%s</title><script>
let zoom = devicePixelRatio
onresize = () => { if (devicePixelRatio != zoom) { zoom = devicePixelRatio; fetch('/zoom=' + zoom.toFixed(2)) } }
onkeydown = e => { if (e.key.length == 1) fetch('/touche=' + encodeURIComponent((e.ctrlKey ? 'Ctrl+' : '') + e.key)) }
</script>"""

KEYS = {
    "ctrl": 29, "maj": 42, "alt": 56, "tab": 15, "entrée": 28, "haut": 103, "bas": 108, "pavé0": 82, "pavé3": 81, "pavé4": 75,
    **dict(zip("&é\"'(-è_ç", range(2, 11))),
    **dict(zip("azertyuiop", range(16, 26))),
    **dict(zip("qsdfghjklm", range(30, 40))),
    **dict(zip("wxcvbn", range(44, 50))),
}


class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        name = urllib.parse.unquote(self.path.strip("/"))
        known = name.startswith("page") or "=" in name
        if known:
            self.server.requests.append(name)
        body = (PAGE % name).encode() if name.startswith("page") else b""
        self.send_response(200 if known else 404)
        self.send_header("Content-Type", "text/html")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *_):
        pass


def wait_for(condition, delay=8):
    end = time.monotonic() + delay
    while time.monotonic() < end:
        if result := condition():
            return result
        time.sleep(0.1)
    return condition()


class Session:
    def __init__(self, name, ladybird, logs):
        self.name = name
        self.ladybird = ladybird
        self.results = []
        self.root = Path(tempfile.mkdtemp(prefix="lb.", dir=os.environ.get("XDG_RUNTIME_DIR")))
        self.log = open(logs / f"{name}.log", "w")
        home = self.root / "home"
        self.env = {k: v for k, v in os.environ.items() if k not in ("DISPLAY", "WAYLAND_DISPLAY", "SWAYSOCK")} | {
            "HOME": str(home),
            "XDG_RUNTIME_DIR": str(self.root),
            "XDG_CONFIG_HOME": str(home / "config"),
            "XDG_DATA_HOME": str(home / "data"),
            "XDG_CACHE_HOME": str(home / "cache"),
            "XDG_STATE_HOME": str(home / "state"),
            "QT_QPA_PLATFORM": "wayland",
            "WLR_BACKENDS": "headless",
            "WLR_LIBINPUT_NO_DEVICES": "1",
            "GIO_USE_VFS": "local",
            "GVFS_DISABLE_FUSE": "1",
        }
        settings = home / "config" / PROFILE / "Settings.json"
        settings.parent.mkdir(parents=True)
        settings.write_text(json.dumps(SETTINGS))
        self.panels_file = home / "data" / PROFILE / "TabPanels.json"

    def __enter__(self):
        self.server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        self.server.requests = []
        threading.Thread(target=self.server.serve_forever, daemon=True).start()

        config = self.root / "sway"
        config.write_text("xwayland disable\noutput HEADLESS-1 resolution 1280x800\n")
        self.start(["dbus-run-session", "--", "sway", "-c", config])
        socket = wait_for(lambda: next(self.root.glob("sway-ipc.*"), None))
        display = wait_for(lambda: next((p for p in self.root.glob("wayland-*") if p.suffix != ".lock"), None))
        self.env |= {"SWAYSOCK": str(socket), "WAYLAND_DISPLAY": display.name}
        self.keyboard = self.start(["clavier"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
        return self

    def __exit__(self, *_):
        self.server.shutdown()
        for sent in (signal.SIGTERM, signal.SIGKILL):
            for pid in self.processes():
                try:
                    os.kill(pid, sent)
                except ProcessLookupError:
                    pass
            wait_for(lambda: not self.processes(), 2)
        self.log.close()
        shutil.rmtree(self.root, ignore_errors=True)

    def processes(self):
        wanted = f"XDG_RUNTIME_DIR={self.root}".encode()
        found = []
        for process in Path("/proc").glob("[0-9]*"):
            try:
                if wanted in (process / "environ").read_bytes().split(b"\0"):
                    found.append(int(process.name))
            except OSError:
                pass
        return found

    def start(self, command, **options):
        return subprocess.Popen(command, env=self.env, **{"stdout": self.log, "stderr": self.log} | options)

    def open(self, pages=0):
        base = f"http://127.0.0.1:{self.server.server_port}"
        self.requests()
        self.browser = self.start([self.ladybird, *(f"{base}/page{n}" for n in range(1, pages + 1))])
        wait_for(lambda: len(self.server.requests) >= max(pages, 1), 30)
        time.sleep(2)
        return self.requests()

    def close(self):
        subprocess.run(["swaymsg", "[app_id=.*] kill"], env=self.env, capture_output=True)
        try:
            self.browser.wait(15)
        except subprocess.TimeoutExpired:
            self.check("Ladybird se ferme", False, True)

    def requests(self):
        seen = self.server.requests[:]
        del self.server.requests[: len(seen)]
        return seen

    def press(self, *keys):
        self.keyboard.stdin.write(" ".join(str(KEYS[key]) for key in keys) + "\n")
        self.keyboard.stdin.flush()
        self.keyboard.stdout.readline()

    def type(self, text):
        for letter in text:
            self.press(letter)

    def titles(self):
        tree = subprocess.run(["swaymsg", "-t", "get_tree"], env=self.env, capture_output=True, text=True).stdout
        found = []

        def walk(node):
            if node.get("app_id"):
                found.append((node["focused"], re.sub(r" [-—] Ladybird$", "", node["name"] or "")))
            for child in node.get("nodes", []) + node.get("floating_nodes", []):
                walk(child)

        walk(json.loads(tree))
        return [title for _, title in sorted(found, key=lambda window: not window[0])]

    def title(self):
        return next(iter(self.titles()), None)

    def panels(self):
        try:
            windows = json.loads(self.panels_file.read_text())["windows"]
        except (OSError, ValueError, KeyError):
            return None
        if not windows:
            return None
        window = max(windows.values(), key=lambda w: w["savedAt"])
        names = {panel["id"]: panel["name"] for panel in window["panels"]}
        groups = {group["id"]: group["name"] for group in window["groups"]}
        return {
            "panneaux": list(names.values()),
            "actif": names.get(window["active"]),
            "onglets": [(names.get(tab["panel"]), groups.get(tab["group"])) for tab in window["tabs"]],
        }

    def patience(self):
        return 1 if any(not passed for _, passed, *_ in self.results) else 12

    def check(self, what, found, wanted):
        self.results.append((what, found == wanted, found, wanted))

    def check_title(self, what, wanted, settled=False):
        if settled:
            time.sleep(0.8)
        else:
            wait_for(lambda: self.title() == wanted, self.patience())
        self.check(what, self.title(), wanted)

    def check_panels(self, what, **wanted):
        def current():
            panels = self.panels() or {}
            return {key: panels.get(key) for key in wanted}

        wait_for(lambda: current() == wanted, self.patience())
        self.check(what, current(), wanted)


def number_row(s):
    s.open(7)
    s.press("é")
    s.check_title("é seul ne change pas d'onglet", "page1", settled=True)
    s.check("é seul arrive dans la page", s.requests(), ["touche=é"])
    for keys, page in {
        ("ctrl", "pavé3"): 3, ("ctrl", "é"): 2, ("ctrl", '"'): 3, ("ctrl", "'"): 4, ("ctrl", "("): 5, ("ctrl", "&"): 1,
        ("ctrl", "è"): 7, ("alt", "-"): 6, ("alt", "&"): 1, ("ctrl", "ç"): 7,
    }.items():
        s.press(*keys)
        s.check_title("+".join(keys), f"page{page}")
    s.check("la page ne reçoit pas ces raccourcis", s.requests(), [])
    s.press("ctrl", "-")
    wait_for(lambda: len(s.server.requests) >= 2, s.patience())
    s.check("ctrl+- fait un zoom arrière", s.requests(), ["touche=Ctrl+-", "zoom=0.90"])
    s.check_title("ctrl+- garde l'onglet", "page7", settled=True)
    s.press("ctrl", "l")
    s.press("ctrl", "é")
    s.check_title("ctrl+é depuis la barre d'adresse", "page2")


def loaded_tabs(s):
    s.open(5)
    s.close()
    s.check("un seul onglet chargé après restauration", s.open(), ["page1"])
    s.press("ctrl", "tab")
    s.check_title("ctrl+tab, seul onglet chargé", "page1", settled=True)
    s.press("ctrl", "pavé4")
    s.check_title("ctrl+4 charge l'onglet 4", "page4")
    wait_for(lambda: s.server.requests, s.patience())
    s.check("page4 est chargée", s.requests(), ["page4"])
    for keys in (("ctrl", "tab"), ("ctrl", "maj", "tab")):
        for page in ("page1", "page4", "page1", "page4"):
            s.press(*keys)
            s.check_title(f"{'+'.join(keys)} vers {page}", page)
    s.check("aucun autre onglet chargé", s.requests(), [])


def panels(s):
    s.open(3)
    s.check_panels("un panneau au départ", onglets=[(s.panels()["actif"], None)] * 3 if wait_for(s.panels) else None)
    first = (s.panels() or {}).get("actif")
    s.press("ctrl", "alt", "n")
    wait_for(lambda: len(s.titles()) == 2, s.patience())
    s.type("travail")
    s.press("entrée")
    s.check_panels("ctrl+alt+n crée un panneau", panneaux=[first, "travail"], actif="travail")
    s.check_title("le panneau vide garde la page", "page1", settled=True)
    s.press("ctrl", "t")
    s.check_panels("ctrl+t ouvre dans le panneau", onglets=[(first, None)] * 3 + [("travail", None)])
    new_tab = s.title()
    s.press("ctrl", "tab")
    s.check_title("ctrl+tab reste dans le panneau", new_tab, settled=True)
    s.press("ctrl", "alt", "haut")
    s.check_title("ctrl+alt+haut revient au dernier onglet", "page1")
    s.check_panels("ctrl+alt+haut change de panneau", actif=first)
    for page in ("page2", "page3", "page1"):
        s.press("ctrl", "tab")
        s.check_title(f"ctrl+tab dans le premier panneau, {page}", page)
    s.close()
    s.open()
    s.check_panels(
        "panneaux gardés après redémarrage",
        panneaux=[first, "travail"],
        actif=first,
        onglets=[(first, None)] * 3 + [("travail", None)],
    )
    s.press("ctrl", "alt", "bas")
    s.check_panels("ctrl+alt+bas ouvre le panneau", actif="travail")
    s.check_title("ouvrir un panneau ne charge pas d'onglet", "page1", settled=True)
    s.press("ctrl", "&")
    s.check_title("ctrl+& prend l'onglet 1 du panneau", new_tab)


def groups(s):
    s.open(3)
    first = (wait_for(s.panels) or {}).get("actif")
    s.press("ctrl", "é")
    s.check_title("onglet 2 choisi", "page2")
    s.press("ctrl", "alt", "g")
    wait_for(lambda: len(s.titles()) == 2, s.patience())
    s.type("lecture")
    s.press("entrée")
    grouped = [(first, None), (first, "lecture"), (first, None)]
    s.check_panels("ctrl+alt+g crée un groupe", onglets=grouped)
    s.check_title("grouper garde l'onglet", "page2", settled=True)
    s.press("ctrl", "w")
    s.check_panels("fermer le seul onglet retire le groupe", onglets=[(first, None)] * 2)
    s.press("ctrl", "maj", "t")
    s.check_panels("ctrl+maj+t remet l'onglet dans son groupe", onglets=grouped)
    s.check_title("ctrl+maj+t rouvre la page", "page2")
    s.close()
    s.open()
    s.check_panels("groupe gardé après redémarrage", onglets=grouped)


SCENARIOS = {"chiffres": number_row, "onglets chargés": loaded_tabs, "panneaux": panels, "groupes": groups}


def run(name, ladybird, logs):
    with Session(name, ladybird, logs) as session:
        try:
            SCENARIOS[name](session)
        except Exception as error:
            session.check("scénario mené au bout", repr(error), None)
        return session.results


def main():
    if len(sys.argv) < 2:
        sys.exit(f"usage: {Path(sys.argv[0]).name} <ladybird> [scénario…]")
    ladybird, names = str(Path(sys.argv[1]).resolve()), sys.argv[2:] or list(SCENARIOS)
    logs = Path(tempfile.mkdtemp(prefix="ladybird-essais."))

    with ThreadPoolExecutor(len(names)) as pool:
        results = dict(zip(names, pool.map(lambda name: run(name, ladybird, logs), names)))

    failed = 0
    for name, checks in results.items():
        wrong = [check for check in checks if not check[1]]
        failed += len(wrong)
        print(f"{name}: {len(checks) - len(wrong)}/{len(checks)}")
        for what, _, found, wanted in wrong:
            print(f"  ÉCHEC {what}\n    attendu: {wanted}\n    obtenu:  {found}")
    if failed:
        sys.exit(f"{failed} échec(s), journaux dans {logs}")
    shutil.rmtree(logs)


main()
