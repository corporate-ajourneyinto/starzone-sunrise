#!/usr/bin/env python3
"""Fetch Konzerte & Festivals articles from starzone.ch into starzone/Data/festivals_content.json.

Uses only Python standard library modules (no third-party packages required).
"""

from __future__ import annotations

import html
import json
import re
import sys
import urllib.parse
import urllib.request
from datetime import datetime, timezone
from html.parser import HTMLParser
from pathlib import Path

BASE_URL = "https://starzone.ch"
LIST_URL = f"{BASE_URL}/de/page/themen?archive_tags=konzerte-festivals"
HEADERS = {
    "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36",
    "Accept-Language": "de-CH,de;q=0.9,en;q=0.8",
}
ROOT_DIR = Path(__file__).resolve().parent.parent
OUTPUT_PATHS = [
    ROOT_DIR / "starzone" / "Data" / "festivals_content.json",
    ROOT_DIR / "web" / "data" / "festivals_content.json",
]


def fetch_html(url: str) -> str:
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=20) as resp:
        data = resp.read()
        charset = resp.headers.get_content_charset() or "utf-8"
        return data.decode(charset, errors="replace")


def clean_text(raw: str) -> str:
    text = html.unescape(raw)
    text = re.sub(r"\s+", " ", text).strip()
    return text


def strip_tags(fragment: str) -> str:
    # Remove script/style blocks first
    fragment = re.sub(r"<(script|style)[^>]*>.*?</\1>", " ", fragment, flags=re.IGNORECASE | re.DOTALL)
    fragment = re.sub(r"<br\s*/?>", "\n", fragment, flags=re.IGNORECASE)
    fragment = re.sub(r"<[^>]+>", " ", fragment)
    return clean_text(fragment)


def parse_listing(listing_html: str) -> list[dict]:
    """Extract starzone-card items from the listing page."""
    # Split on each starzone-card block
    parts = re.split(r'<div[^>]+class="[^"]*starzone-card[^"]*"[^>]*>', listing_html)
    cards: list[dict] = []
    seen_urls: set[str] = set()

    for block in parts[1:]:
        # Trim block cleanly before next grid column if present
        end_marker = block.find('<div class="col-lg-4">')
        if end_marker != -1:
            block = block[:end_marker]

        url_match = re.search(r'data-url="(https?://[^"]+)"', block) or re.search(
            r'href="(/de/page/[^"]+)"[^>]*class="[^"]*stretched-link', block
        ) or re.search(r'class="[^"]*stretched-link[^"]*"[^>]*href="(/de/page/[^"]+)"', block)
        if not url_match:
            continue
        article_url = urllib.parse.urljoin(BASE_URL, html.unescape(url_match.group(1)))
        if article_url in seen_urls or "/themen" in article_url:
            continue
        seen_urls.add(article_url)

        title_match = re.search(r'<h5[^>]*class="[^"]*card-title[^"]*"[^>]*>(.*?)</h5>', block, re.S | re.I)
        title = strip_tags(title_match.group(1)) if title_match else ""
        if not title:
            continue

        img_match = re.search(r'<figure[^>]*class="[^"]*card-img[^"]*"[^>]*>.*?<img[^>]+src="([^"]+)"', block, re.S | re.I)
        image_url = urllib.parse.urljoin(BASE_URL, html.unescape(img_match.group(1))) if img_match else ""

        teaser_match = re.search(r'<div[^>]*class="[^"]*text-dark-neutral-125[^"]*"[^>]*>(.*?)</div>', block, re.S | re.I)
        teaser = strip_tags(teaser_match.group(1)) if teaser_match else ""

        cat_matches = re.findall(r'<div[^>]*class="[^"]*category-chip[^"]*"[^>]*>([^<]+)</div>', block, re.I)
        category = clean_text(cat_matches[-1]) if cat_matches else "Konzerte & Festivals"

        slug = urllib.parse.urlparse(article_url).path.rstrip("/").split("/")[-1]
        cards.append(
            {
                "id": slug,
                "title": title,
                "category": category,
                "teaser": teaser,
                "imageURL": image_url,
                "articleURL": article_url,
            }
        )
    return cards


class ArticleBodyParser(HTMLParser):
    """Extract clean paragraphs and subheadings from an article's HTML."""

    def __init__(self) -> None:
        super().__init__()
        self.in_target_tag: str | None = None
        self.skip_depth = 0
        self.buffer: list[str] = []
        self.blocks: list[dict] = []

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        tag_l = tag.lower()
        if tag_l in ("script", "style", "noscript", "svg", "footer", "nav", "form"):
            self.skip_depth += 1
            return
        if self.skip_depth > 0:
            return
        if tag_l in ("p", "h2", "h3") and self.in_target_tag is None:
            self.in_target_tag = tag_l
            self.buffer = []
        elif tag_l == "br" and self.in_target_tag is not None:
            self.buffer.append(" ")

    def handle_endtag(self, tag: str) -> None:
        tag_l = tag.lower()
        if tag_l in ("script", "style", "noscript", "svg", "footer", "nav", "form"):
            self.skip_depth = max(0, self.skip_depth - 1)
            return
        if self.skip_depth > 0:
            return
        if tag_l == self.in_target_tag:
            text = clean_text("".join(self.buffer))
            if len(text) >= 25 or (tag_l in ("h2", "h3") and len(text) >= 4):
                self.blocks.append({"kind": "heading" if tag_l in ("h2", "h3") else "paragraph", "text": text})
            self.in_target_tag = None
            self.buffer = []

    def handle_data(self, data: str) -> None:
        if self.skip_depth == 0 and self.in_target_tag is not None:
            self.buffer.append(data)


def classify_topic(title: str, lead: str) -> str:
    combined = f"{title} {lead}".lower()
    if "hitzone" in combined:
        return "Hitzone"
    festival_keywords = [
        "festival",
        "openair",
        "open air",
        "caribana",
        "gurten",
        "paléo",
        "paleo",
        "montreux",
        "frauenfeld",
        "heiteren",
        "greenfield",
        "gampel",
        "st. gallen",
        "st gallen",
        "moon&stars",
        "moon & stars",
        "zürich openair",
        "zurich openair",
        "bühne",
        "line-up",
        "lineup",
    ]
    if any(k in combined for k in festival_keywords):
        return "Festivals"
    return "Konzerte"


def enrich_article(card: dict) -> dict:
    try:
        detail_html = fetch_html(card["articleURL"])
    except Exception as exc:
        print(f"  [warn] Detailseite nicht geladen ({card['id']}): {exc}", file=sys.stderr)
        detail_html = ""

    author = "starzone Redaktion"
    published_date = ""
    hero_image = card["imageURL"]
    lead = card["teaser"]
    blocks: list[dict] = []

    if detail_html:
        author_m = re.search(r'<div[^>]*class="[^"]*\bauthor\b[^"]*"[^>]*>(.*?)</div>', detail_html, re.S | re.I)
        if author_m:
            parsed_author = strip_tags(author_m.group(1))
            parsed_author = re.sub(r"^by\s+", "", parsed_author, flags=re.I).strip()
            if parsed_author:
                author = parsed_author

        date_m = re.search(r"Veröffentlicht am\s+([0-9]{1,2}\.\s+[A-Za-zäöüÄÖÜ]+\s+[0-9]{4})", detail_html)
        if date_m:
            published_date = clean_text(date_m.group(1))

        hero_m = re.search(
            r'<div[^>]*class="[^"]*main-media-article[^"]*"[^>]*>.*?<img[^>]+src="([^"]+)"',
            detail_html,
            re.S | re.I,
        )
        if hero_m:
            hero_image = urllib.parse.urljoin(BASE_URL, html.unescape(hero_m.group(1)))

        lead_m = re.search(r'<div[^>]*class="[^"]*mt-4\s+article[^"]*"[^>]*>(.*?)</div>', detail_html, re.S | re.I)
        if lead_m:
            parsed_lead = strip_tags(lead_m.group(1))
            if parsed_lead:
                lead = parsed_lead

        # Narrow to main article body (between main-media-article and related articles / footer)
        body_start = detail_html.find("main-media-article")
        body_slice = detail_html[body_start:] if body_start != -1 else detail_html
        # Cut before "Weitere Artikel" / "Ähnliche Artikel" / footer / starzone-card listings
        for stop_marker in ("starzone-card", "Mehr zu diesem Thema", "Ähnliche Artikel", "<footer"):
            stop_idx = body_slice.find(stop_marker)
            if stop_idx != -1:
                body_slice = body_slice[:stop_idx]

        parser = ArticleBodyParser()
        parser.feed(body_slice)
        seen_texts: set[str] = {lead}
        for blk in parser.blocks:
            txt = blk["text"]
            lower = txt.lower()
            if any(
                noise in lower
                for noise in (
                    "cookie",
                    "datenschutz",
                    "impressum",
                    "newsletter",
                    "alle rechte vorbehalten",
                    "share",
                )
            ):
                continue
            if txt in seen_texts:
                continue
            seen_texts.add(txt)
            blocks.append({"kind": blk["kind"], "text": txt})

    if not blocks and lead:
        blocks = [{"kind": "paragraph", "text": lead}]

    word_count = sum(len(b["text"].split()) for b in blocks) + len(lead.split())
    reading_minutes = max(1, round(word_count / 180))
    topic = classify_topic(card["title"], lead)

    return {
        "id": card["id"],
        "title": card["title"],
        "category": card["category"],
        "topic": topic,
        "lead": lead,
        "author": author,
        "publishedDate": published_date or "Aktuell",
        "imageURL": hero_image or card["imageURL"],
        "thumbnailURL": card["imageURL"] or hero_image,
        "articleURL": card["articleURL"],
        "readingMinutes": reading_minutes,
        "blocks": blocks[:24],
    }


def main() -> None:
    cards: list[dict] = []
    seen_ids: set[str] = set()
    for page in (1, 2):
        url = LIST_URL if page == 1 else f"{LIST_URL}&page={page}"
        print(f"Lade Übersicht Seite {page}: {url}")
        listing_html = fetch_html(url)
        for c in parse_listing(listing_html):
            if c["id"] not in seen_ids:
                seen_ids.add(c["id"])
                cards.append(c)

    print(f"Gefundene Artikel-Karten gesamt: {len(cards)}")

    articles = []
    for idx, card in enumerate(cards[:18], start=1):
        print(f"  [{idx}/{min(len(cards), 18)}] {card['title']}")
        articles.append(enrich_article(card))

    payload = {
        "source": LIST_URL,
        "fetchedAt": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "articles": articles,
    }
    serialized = json.dumps(payload, ensure_ascii=False, indent=2)
    for out_path in OUTPUT_PATHS:
        out_path.parent.mkdir(parents=True, exist_ok=True)
        out_path.write_text(serialized, encoding="utf-8")
        print(f"Gespeichert ({len(articles)} Artikel): {out_path}")


if __name__ == "__main__":
    main()
