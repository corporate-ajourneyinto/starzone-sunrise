#!/usr/bin/env python3
"""Sync Events from amaajourneyinto/dataexchange/msFabric/EventData-Feed.json
and highlights from starzone.ch/de/page/events into both iOS and Web data folders.

Supports single JSON object, JSON array, or NDJSON (JSON Lines) in EventData-Feed.json.
Uses only Python standard library modules.
"""

from __future__ import annotations

import html
import json
import re
import sys
import urllib.parse
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

FABRIC_FEED_URL = (
    "https://raw.githubusercontent.com/amaajourneyinto/dataexchange/main/msFabric/EventData-Feed.json"
)
STARZONE_EVENTS_URL = "https://starzone.ch/de/page/events"
STARZONE_BASE = "https://starzone.ch"

HEADERS = {
    "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36",
    "Accept-Language": "de-CH,de;q=0.9,en;q=0.8",
}

ROOT_DIR = Path(__file__).resolve().parent.parent
OUTPUT_PATHS = [
    ROOT_DIR / "starzone" / "Data" / "events_feed.json",
    ROOT_DIR / "web" / "data" / "events_feed.json",
]


def fetch_text(url: str) -> str:
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=20) as resp:
        data = resp.read()
        charset = resp.headers.get_content_charset() or "utf-8"
        return data.decode(charset, errors="replace")


def clean_text(raw: str) -> str:
    txt = html.unescape(raw or "")
    txt = re.sub(r"\s+", " ", txt).strip()
    return txt


def html_to_paragraphs(raw: str) -> list[str]:
    if not raw:
        return []
    # Split on <br><br> or <br> blocks
    parts = re.split(r"(?:<br\s*/?>\s*){2,}|</p>\s*<p[^>]*>", raw, flags=re.I)
    paragraphs: list[str] = []
    for part in parts:
        part = re.sub(r"<br\s*/?>", "\n", part, flags=re.I)
        part = re.sub(r"<[^>]+>", " ", part)
        lines = [clean_text(line) for line in part.splitlines()]
        joined = "\n".join(line for line in lines if line)
        if joined:
            paragraphs.append(joined)
    return paragraphs


def parse_flexible_json(raw: str) -> list[dict]:
    """Parse a JSON array, single JSON object, or NDJSON (JSON Lines)."""
    stripped = raw.strip()
    if not stripped:
        return []
    try:
        parsed = json.loads(stripped)
        if isinstance(parsed, list):
            return [x for x in parsed if isinstance(x, dict)]
        if isinstance(parsed, dict):
            # Support wrapper like {"events": [...]} or single event object
            for key in ("events", "items", "data", "value"):
                if isinstance(parsed.get(key), list):
                    return [x for x in parsed[key] if isinstance(x, dict)]
            return [parsed]
    except json.JSONDecodeError:
        pass

    # Fallback: NDJSON (one JSON object per line)
    records: list[dict] = []
    for line in stripped.splitlines():
        line = line.strip()
        if not line:
            continue
        try:
            obj = json.loads(line)
            if isinstance(obj, dict):
                records.append(obj)
        except json.JSONDecodeError:
            continue
    return records


def format_swiss_date(iso_str: str | None) -> str:
    if not iso_str:
        return ""
    m = re.match(r"(\d{4})-(\d{2})-(\d{2})", iso_str)
    if not m:
        return iso_str
    return f"{m.group(3)}.{m.group(2)}.{m.group(1)}"


def normalize_fabric_event(rec: dict) -> dict:
    event_id = str(rec.get("eventId") or rec.get("esId") or rec.get("tdlEventId") or hash(rec.get("eventName", "")))
    title = clean_text(rec.get("eventName") or rec.get("esName") or "Veranstaltung")
    artist = clean_text(rec.get("esName") or rec.get("artists") or title)
    venue = clean_text(rec.get("eventVenue") or "")
    city = clean_text(rec.get("eventCity") or "").title()
    street = clean_text(rec.get("eventStreet") or "")
    zip_code = clean_text(rec.get("eventZip") or "")
    address = ", ".join(p for p in [street, f"{zip_code} {city}".strip()] if p)

    iso_start = rec.get("eventDateIso8601") or rec.get("dateRangeStart") or rec.get("eventDate") or ""
    date_start_fmt = format_swiss_date(rec.get("dateRangeStart") or iso_start)
    date_end_fmt = format_swiss_date(rec.get("dateRangeEnd") or "")
    date_label = date_start_fmt if (not date_end_fmt or date_end_fmt == date_start_fmt) else f"{date_start_fmt} – {date_end_fmt}"
    event_time = (rec.get("eventTime") or "")[:5]

    min_p = rec.get("minPrice") if rec.get("minPrice") is not None else rec.get("eventminPrice")
    max_p = rec.get("maxPrice") if rec.get("maxPrice") is not None else rec.get("eventmaxPrice")
    price_cats_raw = rec.get("priceCategories") or ""
    price_categories = [clean_text(c) for c in price_cats_raw.split(";") if clean_text(c)]

    image_url = (
        rec.get("fanticketImage")
        or rec.get("esPictureBig")
        or rec.get("esPicture")
        or rec.get("eventfanticketImage")
        or ""
    )
    ticket_url = rec.get("eventEvoLink") or rec.get("eventLink") or rec.get("esLink") or "https://starzone.ch/de/page/events"

    category = clean_text(rec.get("mdmMainCategory") or rec.get("esCategories") or "Event")
    sub_cat = clean_text(rec.get("esCategories") or "")
    if sub_cat and sub_cat.lower() != category.lower():
        genre = sub_cat.title()
    else:
        genre = category

    badges: list[str] = ["MS Fabric Feed"]
    if rec.get("ticketdirect"):
        badges.append("Priority Tickets")
    if rec.get("fanticket"):
        badges.append("Fanticket")
    if rec.get("marketingLabels"):
        for lbl in str(rec["marketingLabels"]).split(","):
            lbl_c = clean_text(lbl)
            if lbl_c:
                badges.append(lbl_c)

    rating_str = clean_text(str(rec.get("artistRating") or "")).replace(",", ".")
    try:
        rating_val = float(rating_str) if rating_str else None
    except ValueError:
        rating_val = None

    return {
        "id": f"fabric-{event_id}",
        "source": "msFabric",
        "isHighlight": True,
        "title": title,
        "artist": artist,
        "venue": venue,
        "city": city,
        "address": address,
        "dateLabel": date_label or "Demnächst",
        "timeLabel": event_time,
        "startIso": iso_start,
        "category": category,
        "genre": genre,
        "badges": badges,
        "imageURL": image_url,
        "ticketURL": ticket_url,
        "minPrice": min_p,
        "maxPrice": max_p,
        "priceCategories": price_categories,
        "rating": rating_val,
        "ratingCount": rec.get("numberArtistRatings") or 0,
        "promoter": clean_text(rec.get("mdmPromoter Name") or ""),
        "paragraphs": html_to_paragraphs(rec.get("esText") or ""),
    }


def parse_starzone_events_page(page_html: str) -> list[dict]:
    """Extract event-card items from https://starzone.ch/de/page/events."""
    parts = re.split(r'<div[^>]+class="[^"]*event-card[^"]*"[^>]*>', page_html)
    items: list[dict] = []
    seen_links: set[str] = set()

    for block in parts[1:]:
        # Strip HTML comments (starzone templates contain commented placeholder dates)
        block = re.sub(r"<!--.*?-->", "", block, flags=re.S)
        # Keep only up to end of card link
        link_m = re.search(r'<a[^>]+href="(/de/page/event/[^"]+)"[^>]*class="[^"]*stretched-link', block, re.I) or re.search(
            r'href="(/de/page/event/[^"]+)"', block, re.I
        )
        if not link_m:
            continue
        rel_url = html.unescape(link_m.group(1))
        full_url = urllib.parse.urljoin(STARZONE_BASE, rel_url)
        if full_url in seen_links:
            continue
        seen_links.add(full_url)

        title_m = re.search(r'class="[^"]*card-title[^"]*"[^>]*>(.*?)</div>', block, re.S | re.I) or re.search(
            r'<h[345][^>]*class="[^"]*card-title[^"]*"[^>]*>(.*?)</h[345]>', block, re.S | re.I
        )
        title = clean_text(re.sub(r"<[^>]+>", " ", title_m.group(1))) if title_m else ""
        if not title:
            continue

        img_m = re.search(r'<img[^>]+src="([^"]+)"', block, re.I)
        image_url = urllib.parse.urljoin(STARZONE_BASE, html.unescape(img_m.group(1))) if img_m else ""

        badges = [
            clean_text(re.sub(r"<[^>]+>", " ", b))
            for b in re.findall(r'<span[^>]*class="[^"]*event-chip[^"]*"[^>]*>(.*?)</span>', block, re.S | re.I)
        ]
        badges = [b for b in badges if b]

        date_m = re.search(r"(\d{2}\.\d{2}\.\d{4}(?:\s*[-–]\s*\d{2}\.\d{2}\.\d{4})?)", block)
        date_label = clean_text(date_m.group(1)) if date_m else "Demnächst"
        start_iso = ""
        first_date_m = re.search(r"(\d{2})\.(\d{2})\.(\d{4})", date_label)
        if first_date_m:
            start_iso = f"{first_date_m.group(3)}-{first_date_m.group(2)}-{first_date_m.group(1)}T18:00:00+02:00"

        loc_m = re.search(r'dd-location[^>]*></i>(.*?)</div>', block, re.S | re.I)
        loc_raw = clean_text(re.sub(r"<[^>]+>", " ", loc_m.group(1))) if loc_m else ""
        venue, city = loc_raw, ""
        if "," in loc_raw:
            parts_loc = [p.strip() for p in loc_raw.rsplit(",", 1)]
            venue = parts_loc[0]
            city = parts_loc[1].title()

        is_festival = any(w in title.lower() for w in ("festival", "openair", "open air", "caribana", "sunice", "gurten", "paléo", "montreux", "moon&stars", "gampel", "greenfield", "summerdays"))
        slug = rel_url.rstrip("/").split("/")[-1]

        items.append(
            {
                "id": f"starzone-{slug}",
                "source": "starzone.ch",
                "isHighlight": len(items) < 6,
                "title": title,
                "artist": title,
                "venue": venue or "Schweiz",
                "city": city or "Schweiz",
                "address": loc_raw,
                "dateLabel": date_label,
                "timeLabel": "",
                "startIso": start_iso,
                "category": "Festival" if is_festival else "Konzert & Event",
                "genre": "Festival" if is_festival else "Live-Event",
                "badges": badges or ["starzone Event"],
                "imageURL": image_url,
                "ticketURL": full_url,
                "minPrice": None,
                "maxPrice": None,
                "priceCategories": [],
                "rating": None,
                "ratingCount": 0,
                "promoter": "starzone presented by Sunrise",
                "paragraphs": [
                    f"{title} findet am {date_label} in {loc_raw or 'der Schweiz'} statt. Sichere dir deine Tickets mit exklusiven starzone & Sunrise Vorteilen."
                ],
            }
        )
    return items[:24]


def main() -> None:
    print(f"Lade MS Fabric Feed: {FABRIC_FEED_URL}")
    fabric_raw = fetch_text(FABRIC_FEED_URL)
    fabric_records = parse_flexible_json(fabric_raw)
    fabric_events = [normalize_fabric_event(r) for r in fabric_records]
    print(f"  -> {len(fabric_events)} Event(s) aus EventData-Feed.json geladen")

    starzone_events: list[dict] = []
    try:
        print(f"Lade starzone.ch Events: {STARZONE_EVENTS_URL}")
        ev_html = fetch_text(STARZONE_EVENTS_URL)
        starzone_events = parse_starzone_events_page(ev_html)
        print(f"  -> {len(starzone_events)} Event(s) von starzone.ch/de/page/events geladen")
    except Exception as exc:
        print(f"  [warn] starzone.ch Events nicht geladen: {exc}", file=sys.stderr)

    # MS Fabric events always appear first, followed by starzone.ch highlights & catalog
    combined = fabric_events + starzone_events
    payload = {
        "fabricFeedURL": FABRIC_FEED_URL,
        "starzoneEventsURL": STARZONE_EVENTS_URL,
        "fetchedAt": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "fabricCount": len(fabric_events),
        "totalCount": len(combined),
        "events": combined,
    }

    serialized = json.dumps(payload, ensure_ascii=False, indent=2)
    for out_path in OUTPUT_PATHS:
        out_path.parent.mkdir(parents=True, exist_ok=True)
        out_path.write_text(serialized, encoding="utf-8")
        print(f"Gespeichert ({len(combined)} Events): {out_path}")


if __name__ == "__main__":
    main()
