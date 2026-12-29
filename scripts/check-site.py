"""Check the static site and README. Pass --update to regenerate search data."""
import argparse
import html
import json
import re
import struct
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parents[1]
SITE = ROOT / "site"
DOCS = SITE / "docs"
BASE = "https://mr-karan.github.io/daymark/"
errors = []
links = []
anchors = {}
entries = []


def check(ok, message):
    if not ok:
        errors.append(message)


class Page(HTMLParser):
    def __init__(self, path):
        super().__init__()
        self.path = path
        self.inside = False
        self.in_heading = False
        self.sections = []
        anchors[path] = set()

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if "id" in attrs:
            target = attrs["id"]
            check(target not in anchors[self.path], f"{self.path}: duplicate id {target}")
            anchors[self.path].add(target)
        for key in ("src", "href"):
            if key in attrs:
                links.append((self.path, attrs[key], tag != "a"))
        for source in attrs.get("srcset", "").split(","):
            if source.strip():
                links.append((self.path, source.split()[0], True))
        if attrs.get("property") == "og:image":
            links.append((self.path, attrs["content"], True))
        if tag == "main":
            self.inside = self.path.parent == DOCS
        if tag == "nav":
            self.inside = False
        if self.inside and tag in ("h1", "h2", "h3"):
            self.in_heading = True
            fragment = "" if tag == "h1" else "#" + attrs["id"]
            self.sections.append(dict(url=self.path.name + fragment, level=int(tag[1]),
                                      heading="", text=""))

    def handle_endtag(self, tag):
        if tag in ("h1", "h2", "h3"):
            self.in_heading = False
        if tag == "main":
            self.inside = False

    def handle_data(self, data):
        if self.inside and self.sections:
            field = "heading" if self.in_heading else "text"
            self.sections[-1][field] += data + (" " if field == "text" else "")


def audit_copy(path, source):
    text = html.unescape(source)
    for example in re.findall(r"open_find[^\n<]*", text):
        check('"text"' in example and '"query"' not in example, f"{path}: {example}")
    check(not re.search(r"rss-check\.png|co-authored-by:|generated (?:by|with) (?:ai|chatgpt|codex|claude)",
                        text, re.I), f"{path}: stale capture or attribution")


def resolve(origin, url, asset):
    if url.startswith(BASE):
        origin = SITE / "index.html"
        url = "./" + url[len(BASE):]
    parts = urlsplit(url)
    if parts.scheme or parts.netloc:
        check(not asset and parts.scheme == "https", f"{origin}: external dependency {url}")
        check(not re.search(r"/(?:LICENSE|CONTRIBUTING\.md)$", parts.path), f"{origin}: {url}")
        return
    path = unquote(parts.path)
    target = (origin.parent / path).resolve() if path else origin
    if target.is_dir():
        target /= "index.html"
    check(target.is_file() and (SITE if SITE in origin.parents else ROOT) in target.parents,
          f"{origin}: broken path {url}")
    if parts.fragment:
        check(unquote(parts.fragment) in anchors.get(target, set()), f"{origin}: missing anchor {url}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--update", action="store_true")
    args = parser.parse_args()
    docs = sorted(DOCS.rglob("*.html"))
    check(len(docs) == 17, f"Expected 17 docs pages, found {len(docs)}")
    audit_copy(ROOT / "SKILL.md", (ROOT / "SKILL.md").read_text())
    for path in [ROOT / "README.md", *sorted(SITE.rglob("*.html"))]:
        source = path.read_text()
        audit_copy(path, source)
        page = Page(path)
        page.feed(source)
        if path.suffix == ".md":
            for label in re.findall(r"^#+ (.+)$", source, re.M):
                anchors[path].add(re.sub(r"[^\w -]", "", label.lower()).replace(" ", "-"))
            for image, url in re.findall(r"(!?)\[[^\]\n]*\]\(([^)\s]+)\)", source):
                links.append((path, url, bool(image)))
        elif path in docs:
            for section in page.sections:
                section["page"] = page.sections[0]["heading"].strip()
                section["heading"] = section["heading"].strip()
                section["text"] = " ".join(section["text"].split())
                entries.append(section)
    for path in SITE.rglob("*.css"):
        css = path.read_text()
        check("@import" not in css and "@font-face" not in css, f"{path}: external styles or fonts")
        for url in re.findall(r"""url\(['"]?([^'")]+)""", css):
            links.append((path, url, True))
    for path in SITE.rglob("*.js"):
        if path.name != "search-index.js":
            audit_copy(path, path.read_text())
            check(not re.search(r"https?://", path.read_text()), f"{path}: remote URL")
    for link in links:
        resolve(*link)

    index = DOCS / "search-index.json"
    # file: pages cannot fetch sibling JSON in common browsers.
    fallback = DOCS / "search-index.js"
    payload = json.dumps(entries, ensure_ascii=False, indent=2) + "\n"
    script = "window.daymarkIndex = " + json.dumps(entries, ensure_ascii=False) + ";\n"
    if args.update and not errors:
        index.write_text(payload)
        fallback.write_text(script)
    if index.exists() and fallback.exists():
        data = json.loads(index.read_text())
        check(data == entries and fallback.read_text() == script, "Search data stale. Run with --update")
        for row in data:
            resolve(index, row["url"], True)
    else:
        errors.append("Missing search data. Run with --update")

    shots = sorted((ROOT / "assets/screenshots").glob("*.png"))
    check(len(shots) == 13, f"Expected 13 screenshots, found {len(shots)}")
    for shot in shots:
        for width in (0, 1280, 2560):
            path = SITE / f"assets/shots/{shot.stem}-{width}.png" if width else shot
            if not path.is_file():
                errors.append(f"Missing {path}")
                continue
            w, height = struct.unpack(">II", path.read_bytes()[16:24])
            check(path.stat().st_size > 10240 and w == (width or 2560) and height * 64 == w * 41,
                  f"Unexpected PNG size {path}")
    for size in (64, 128, 180, None):
        filename = f"daymark-mark-{size}.png" if size else "favicon.png"
        icon = SITE / "assets/brand" / filename
        check(struct.unpack(">II", icon.read_bytes()[16:24]) == (size or 64,) * 2,
              f"Unexpected brand dimensions {icon}")
    card = SITE / "assets/og-card.png"
    check(struct.unpack(">II", card.read_bytes()[16:24]) == (1200, 630)
          and card.stat().st_size <= 250000, "Unexpected social card size")
    if errors:
        raise SystemExit("\n".join(errors))
    print(f"OK: {len(docs)} docs pages + landing page + README, {len(links)} references")
    print(f"OK: {len(entries)} indexed headings, JSON and offline search agree")
    print("OK: local assets, fragments, open_find examples and copy checks")
    print("OK: 13 screenshots + 26 derivatives over 10 KiB, 1200x630 social card")


if __name__ == "__main__":
    main()
