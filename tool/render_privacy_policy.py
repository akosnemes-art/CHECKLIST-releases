"""Render the bundled privacy notices as one static public GitHub Pages site."""

from html import escape
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DESTINATION = ROOT / "dist" / "github-policy"
LANGUAGES = {
    "en": "English",
    "hu": "Magyar",
    "fr": "Français",
    "cs": "Čeština",
    "de": "Deutsch",
    "zh": "简体中文",
}


def page(code):
    source = ROOT / "assets" / "privacy_policy" / f"{code}.md"
    paragraphs = source.read_text(encoding="utf-8").strip().split("\n\n")
    title = escape(paragraphs[0].removeprefix("# "))
    parts = []
    for paragraph in paragraphs[1:]:
        if paragraph.startswith("## "):
            parts.append(f"<h2>{escape(paragraph[3:])}</h2>")
        else:
            parts.append(f"<p>{escape(paragraph)}</p>")
    contact = "akosnemes@proton.me"
    body = "\n".join(parts).replace(contact, f'<a href="mailto:{contact}">{contact}</a>')
    languages = " ".join(
        f'<a lang="{lang}" hreflang="{lang}" href="{filename(lang)}">{name}</a>'
        if lang != code else f'<strong>{name}</strong>'
        for lang, name in LANGUAGES.items()
    )
    return f"""<!doctype html>
<html lang="{code}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="referrer" content="no-referrer">
<title>{title}</title>
<style>
:root {{color-scheme:light dark;font:112.5%/1.6 system-ui,sans-serif}}
body {{max-width:42rem;margin:auto;padding:1.5rem 5vw 4rem;overflow-wrap:anywhere}}
nav {{display:flex;gap:.4rem 1rem;flex-wrap:wrap;font-size:.9rem}}
h1,h2 {{line-height:1.2;text-wrap:balance;margin:1.6em 0 .5em}}
h1 {{font-size:clamp(1.8rem,6vw,2.5rem)}}
h2 {{font-size:1.32rem}}
a {{color:#63239a;text-underline-offset:.16em}}
@media(prefers-color-scheme:dark){{a{{color:#d6b4ff}}}}
</style>
</head>
<body>
<nav>{languages}</nav>
<main>
<h1>{title}</h1>
{body}
</main>
</body>
</html>
"""


def filename(code):
    return "index.html" if code == "en" else f"{code}.html"


if __name__ == "__main__":
    DESTINATION.mkdir(parents=True, exist_ok=True)
    for language in LANGUAGES:
        (DESTINATION / filename(language)).write_text(page(language), encoding="utf-8")
    (DESTINATION / ".nojekyll").touch()
