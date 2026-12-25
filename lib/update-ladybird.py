"""Écrit dans ladybird.json la dernière version du dépôt RPM officiel, après vérification de sa signature."""

import base64
import gzip
import hashlib
import json
import subprocess
import sys
import tempfile
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

REPO = "https://rpm.ladybird.org/"
KEY = Path(__file__).parent.parent / "nix/pkgs/ladybird.gpg"
NS = {
    "repo": "http://linux.duke.edu/metadata/repo",
    "rpm": "http://linux.duke.edu/metadata/common",
}


def fetch(path):
    request = urllib.request.Request(REPO + path, headers={"User-Agent": "dotfiles"})
    with urllib.request.urlopen(request, timeout=30) as response:
        return response.read()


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
    index = fetch("repodata/repomd.xml")
    check_signature(index, fetch("repodata/repomd.xml.asc"))

    primary = ET.fromstring(index).find("repo:data[@type='primary']", NS)
    packages = fetch(primary.find("repo:location", NS).get("href"))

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
        "hash": "sha256-" + base64.b64encode(sha256).decode(),
    }


pin = Path(sys.argv[1])
current = json.loads(pin.read_text())
latest = find_latest()

if latest != current:
    print(f"Ladybird: {current['version']} → {latest['version']}")
    pin.write_text(json.dumps(latest, indent=2) + "\n")
