#!/usr/bin/env python3
"""Meydan okuma için gereken Game Center kayıtlarını App Store Connect'te oluşturur.

    python3 Tools/setup_game_center.py            # yalnızca ne yapacağını gösterir
    python3 Tools/setup_game_center.py --create   # oluşturur

Kimlikler sonradan DEĞİŞTİRİLEMEZ. Var olan kayıt yeniden oluşturulmaz; yarıda kalırsa tekrar çalıştırılabilir.
Kayıtları yayına almaz: onları uygulamanın yeni sürümüyle birlikte incelemeye göndermek gerekir.
Gerekli: `asc` komutu ve App Store Connect girişi.
"""

import json
import subprocess
import sys
import tempfile
import urllib.request
from pathlib import Path

APP = "6760556862"
IMAGES = Path(__file__).resolve().parent.parent / "docs" / "game-center"
LOCALE = "tr"

# ChallengeService ve GameCenterService'teki kimliklerle aynı olmalı.
LEADERBOARD = "com.novablock.challenge"
CHALLENGE = "com.novablock.challenge.endless"
ACTIVITY = "com.novablock.activity.challenge"

CREATE = "--create" in sys.argv[1:]


def asc(*args):
    result = subprocess.run(["asc", *args, "--output", "json"], capture_output=True, text=True)
    if result.returncode != 0:
        sys.exit(f"Durdu: asc {' '.join(args[:3])}\n{result.stderr.strip()}")
    return json.loads(result.stdout) if result.stdout.strip() else {}


def items(*args):
    return asc(*args)["data"]


def ensure(label, existing, create):
    """Kaydı bulur ya da oluşturur. Deneme çalıştırmasında yoksa None döner."""
    if existing:
        print(f"  var      {label}")
        return existing[0]["id"]
    if not CREATE:
        print(f"  EKLENECEK {label}")
        return None
    record = create()["data"]
    print(f"  eklendi  {label}")
    return record["id"]


def find(kind, vendor_id):
    return [r for r in items("game-center", kind, "list", "--app", APP) if r["attributes"]["vendorIdentifier"] == vendor_id]


def create_leaderboard():
    # `asc game-center leaderboards create` gizlilik seçeneği sunmaz; istek doğrudan gönderilir.
    detail = items("game-center", "details", "list", "--app", APP)[0]["id"]
    body = {"data": {
        "type": "gameCenterLeaderboards",
        "attributes": {
            "referenceName": "Challenge", "vendorIdentifier": LEADERBOARD, "defaultFormatter": "INTEGER",
            "scoreSortType": "DESC", "submissionType": "BEST_SCORE", "visibility": "HIDE_FOR_ALL",
        },
        "relationships": {"gameCenterDetail": {"data": {"type": "gameCenterDetails", "id": detail}}},
    }}
    return asc("api", "POST", "/v1/gameCenterLeaderboards", "--confirm", "--body", json.dumps(body))


def localize(kind, singular, record, name, description, image):
    """İlk sürüme Türkçe ad, açıklama ve görsel ekler."""
    version = localization = None
    if record:
        versions = items("game-center", kind, "versions", "list", f"--{singular}-id", record)
        # `create --create-initial-version` asc 5.14'te hata veriyor; sürüm ayrıca eklenir.
        version = ensure("sürüm", versions, lambda: asc(
            "game-center", kind, "versions", "create", f"--{singular}-id", record))
        found = [] if version is None else items("game-center", kind, "localizations", "list", "--version-id", version)
        localization = [r for r in found if r["attributes"]["locale"] == LOCALE]
    localization = ensure(f"Türkçe metin: {name}", localization, lambda: asc(
        "game-center", kind, "localizations", "create", "--version-id", version,
        "--locale", LOCALE, "--name", name, "--description", description))
    resource = f"gameCenter{singular.capitalize()}"
    add_image(resource, "localization", f"{resource}Localizations", localization, "image", image)
    # Bu olmadan Apple öğeyi incelemeye kabul etmiyor.
    add_image(resource, "version", f"{resource}Versions", version, "defaultImage", image)


def add_image(resource, relationship, owner_type, owner, link, image):
    """Görseli Türkçe metne ya da sürümün varsayılanına bağlar."""
    label = f"görsel ({relationship}): {image}"
    current = asc("api", "GET", f"/v1/{owner_type}/{owner}/{link}").get("data") if owner else None
    ensure(label, [current] if current else [], lambda: upload(resource, relationship, owner_type, owner, image))


def upload(resource, relationship, owner_type, owner, image):
    with tempfile.TemporaryDirectory() as folder:
        png = Path(folder) / (Path(image).stem + ".png")
        subprocess.run(["sips", "-s", "format", "png", str(IMAGES / image), "--out", str(png)], check=True, capture_output=True)
        content = png.read_bytes()
    kind = f"{resource}Images"
    record = asc("api", "POST", f"/v1/{kind}", "--confirm", "--body", json.dumps({"data": {
        "type": kind,
        "attributes": {"fileName": png.name, "fileSize": len(content)},
        "relationships": {relationship: {"data": {"type": owner_type, "id": owner}}},
    }}))
    for part in record["data"]["attributes"]["uploadOperations"]:
        request = urllib.request.Request(
            part["url"], method=part["method"], data=content[part["offset"]:part["offset"] + part["length"]],
            headers={h["name"]: h["value"] for h in part["requestHeaders"]})
        urllib.request.urlopen(request, timeout=120).close()
    return asc("api", "PATCH", f"/v1/{kind}/{record['data']['id']}", "--confirm", "--body", json.dumps({"data": {
        "type": kind, "id": record["data"]["id"], "attributes": {"uploaded": True},
    }}))


def main():
    print("OLUŞTURULUYOR" if CREATE else "DENEME: hiçbir şey değiştirilmiyor")

    print(f"\nGizli tablo {LEADERBOARD}")
    leaderboard = ensure("tablo", find("leaderboards", LEADERBOARD), create_leaderboard)
    texts = items("game-center", "leaderboards", "localizations", "list", "--leaderboard-id", leaderboard) if leaderboard else []
    ensure("Türkçe metin: Meydan Okuma", texts, lambda: asc(
        "game-center", "leaderboards", "localizations", "create", "--leaderboard-id", leaderboard,
        "--locale", LOCALE, "--name", "Meydan Okuma"))

    print(f"\nMeydan okuma {CHALLENGE}")
    challenge = ensure("meydan okuma", find("challenges", CHALLENGE), lambda: asc(
        "game-center", "challenges", "create", "--app", APP, "--reference-name", "Endless",
        "--vendor-id", CHALLENGE, "--leaderboard-id", leaderboard, "--repeatable", "true"))
    localize("challenges", "challenge", challenge, "En Yüksek Skor",
             "Boş tahtayla başla, çizgileri kır, arkadaşlarının skorunu geç.", "meydan-okuma.jpg")

    print(f"\nEtkinlik {ACTIVITY}")
    activity = ensure("etkinlik", find("activities", ACTIVITY), lambda: asc(
        "game-center", "activities", "create", "--app", APP, "--reference-name", "Challenge",
        "--vendor-id", ACTIVITY, "--play-style", "ASYNCHRONOUS", "--min-players", "1", "--max-players", "1"))
    localize("activities", "activity", activity, "Meydan Okuma",
             "Boş tahtayla yeni bir deneme başlat.", "etkinlik.jpg")
    if CREATE:
        asc("game-center", "activities", "leaderboards", "set", "--activity-id", activity, "--ids", leaderboard)
        print("  bağlandı etkinlik → tablo")
    else:
        print("  BAĞLANACAK etkinlik → tablo")


main()
