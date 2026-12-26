"""Épingle dans nix/pkgs la dernière version officielle de Ladybird, signature vérifiée, et le dernier état du fork."""

import base64
import gzip
import hashlib
import json
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

REPO = "https://rpm.ladybird.org/"
FORK = "Priax/ladybird"
BRANCH = "groupes-onglets"
AUTHOR = "Priax"
KEY = Path(__file__).parent.parent / "nix/pkgs/ladybird.gpg"
NS = {
    "repo": "http://linux.duke.edu/metadata/repo",
    "rpm": "http://linux.duke.edu/metadata/common",
}


def fetch(url):
    request = urllib.request.Request(url, headers={"User-Agent": "dotfiles"})
    with urllib.request.urlopen(request, timeout=30) as response:
        return response.read()


def sri(algorithm, digest):
    return f"{algorithm}-{base64.b64encode(digest).decode()}"


def check_signature(content, signature):
    with tempfile.TemporaryDirectory() as folder:
        content_file = Path(folder, "repomd.xml")
        signature_file = Path(folder, "repomd.xml.asc")
        content_file.write_bytes(content)
        signature_file.write_bytes(signature)

        command = ["gpgv", "--keyring", KEY.resolve(), signature_file, content_file]
        result = subprocess.run(command, capture_output=True, text=True)

    if result.returncode != 0:
        sys.exit(f"Ladybird: signature du dépôt refusée\n{result.stderr}")


def fetch_package_list():
    index = fetch(REPO + "repodata/repomd.xml")
    check_signature(index, fetch(REPO + "repodata/repomd.xml.asc"))

    primary = ET.fromstring(index).find("repo:data[@type='primary']", NS)
    packages = fetch(REPO + primary.find("repo:location", NS).get("href"))

    if hashlib.sha256(packages).hexdigest() != primary.find("repo:checksum", NS).text:
        sys.exit("Ladybird: la liste des paquets ne correspond pas à sa signature")

    return ET.fromstring(gzip.decompress(packages))


def version_key(package):
    version = package.find("rpm:version", NS)
    release = version.get("rel").split(".")[0]
    return [int(part) for part in version.get("ver").split(".")] + [int(release)]


def find_latest():
    packages = [
        package
        for package in fetch_package_list().findall("rpm:package", NS)
        if package.find("rpm:name", NS).text == "ladybird" and package.find("rpm:arch", NS).text == "x86_64"
    ]
    latest = max(packages, key=version_key)
    sha256 = bytes.fromhex(latest.find("rpm:checksum[@type='sha256']", NS).text)

    return {
        "version": latest.find("rpm:version", NS).get("ver"),
        "url": REPO + latest.find("rpm:location", NS).get("href"),
        "hash": sri("sha256", sha256),
    }


def find_sources(version):
    command = ["nix", "flake", "prefetch", "--json", f"github:LadybirdBrowser/ladybird/{version}"]
    result = json.loads(subprocess.run(command, check=True, stdout=subprocess.PIPE).stdout)
    folder = Path(result["storePath"])

    overrides = json.loads((folder / "vcpkg.json").read_text())["overrides"]
    commit = next(o["version"] for o in overrides if o["name"] == "llvm-libc").split("#")[0]
    portfile = (folder / "Meta/CMake/vcpkg/overlay-ports/llvm-libc/portfile.cmake").read_text()
    sha512 = re.search(r"SHA512 ([0-9a-f]{128})", portfile)[1]

    return folder / "Cargo.lock", {
        "sources": result["hash"],
        "llvm": {"commit": commit, "hash": sri("sha512", bytes.fromhex(sha512))},
    }


def find_panels(current):
    commits = json.loads(fetch(f"https://api.github.com/repos/{FORK}/commits?sha={BRANCH}&per_page=100"))
    head = commits[0]["sha"]
    if head == current.get("commit"):
        return current

    base = next((c["sha"] for c in commits if c["commit"]["author"]["name"] != AUTHOR), None)
    if base in (None, head):
        sys.exit(f"Ladybird: pas de base trouvée pour la branche {BRANCH}")

    diff = fetch(f"https://github.com/{FORK}/compare/{base}...{head}.diff")
    return {"base": base, "commit": head, "hash": sri("sha256", hashlib.sha256(diff).digest())}


folder = Path(sys.argv[1])
pin = folder / "ladybird.json"
current = json.loads(pin.read_text())
latest = {**current, **find_latest()}

if latest["version"] != current["version"] or "sources" not in current:
    print(f"Ladybird: {current['version']} → {latest['version']}")
    cargo_lock, sources = find_sources(latest["version"])
    latest.update(sources)
    shutil.copyfile(cargo_lock, folder / "ladybird-cargo.lock")

latest["panneaux"] = find_panels(current.get("panneaux", {}))
if latest["panneaux"] != current.get("panneaux"):
    print(f"Ladybird: panneaux au commit {latest['panneaux']['commit'][:11]}")

if latest != current:
    pin.write_text(json.dumps(latest, indent=2) + "\n")
