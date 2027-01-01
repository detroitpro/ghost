"""The website (docs/site.md): everything it shows is there, and it brings nothing else along."""

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SITE = ROOT / "site"
PAGE = (SITE / "index.html").read_text()
STYLE = (SITE / "style.css").read_text()
REPO = "https://github.com/detroitpro/ghost"


def test_every_file_it_names_is_there():
    named = re.findall(r'(?:src|href|poster)="([^"#:]+)"', PAGE) + re.findall(
        r"url\(([^)]+)\)", STYLE
    )
    # /agents.md is docs/agent-setup.md, copied when the page goes online.
    missing = [f for f in named if f != "/" and not (SITE / f).is_file()]
    assert missing == []


def test_every_place_on_the_page_exists():
    for place in re.findall(r'href="#([^"]+)"', PAGE):
        assert f'id="{place}"' in PAGE, place


def test_links_into_the_repository_lead_somewhere():
    for path in re.findall(rf"{REPO}/blob/main/([^\"#)]+)", PAGE + (SITE / "llms.txt").read_text()):
        assert (ROOT / path).is_file(), path


def test_no_scripts_and_nothing_from_elsewhere():
    assert "<script" not in PAGE and "@import" not in STYLE
    assert re.findall(r'(?:src|poster)="https?:', PAGE) == []
    assert re.findall(r'<link[^>]+rel="(?:stylesheet|preload|icon)"[^>]+href="https?:', PAGE) == []
    assert "http" not in STYLE


def test_the_first_look_is_light():
    first = [
        "index.html",
        "style.css",
        "icon.svg",
        *(f"fonts/{f.name}" for f in (SITE / "fonts").iterdir()),
    ]
    assert sum((SITE / f).stat().st_size for f in first) < 70_000
    assert (SITE / "media/poster.jpg").stat().st_size < 150_000
    assert (SITE / "media/og.jpg").stat().st_size < 150_000
    assert (SITE / "media/ghost.mp4").stat().st_size < 8_000_000


def test_the_big_numbers_are_the_measured_ones():
    numbers = (ROOT / "docs/numbers.md").read_text()
    for said in (
        "0.3 GB of memory",
        "47 MB, everything included",
        "2.9 GB",
        "39 MB",
        "0.0%",
        "13,000",
        "64,900",
    ):
        assert said in numbers, said
