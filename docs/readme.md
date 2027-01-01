---
updated: 01. jan. 2027
---

# Online help – setup

The help site is in `docs`. It contains the localized landing pages,
the Markdown articles used by Business Central, and the shared browser assets.

## Business Central integration

`app.json` points the Marketplace help link to the English landing page and uses
the locale placeholder for context-sensitive help:

```json
"help": "https://larsamadsen.github.io/DragNDrop/en-US/",
"contextSensitiveHelpUrl": "https://larsamadsen.github.io/DragNDrop/{0}/",
"supportedLocales": [
  "en-US",
  "da-DK"
]
```

`{0}` is replaced by Business Central with the user's supported locale. Each AL
page sets `ContextSensitiveHelpPage` to an article filename, such as
`calendar-view.html`. The same topic filename must exist in each supported
locale, and its Markdown front matter must define the matching permalink.

## Folder structure

- `index.html` redirects to the last selected supported language, defaulting to
  `en-US`.
- `en-US/` and `da-DK/` contain a landing page, navigation/content Markdown in
  `IndexMD/`, and the localized context-sensitive articles.
- `script/` contains the shared Markdown renderer and page logic.
- `css/` contains the shared stylesheet.
- `default.txt` contains optional `key: value` defaults for the dynamic viewer.
- `spec.md` documents the current site structure and routing.

## GitHub Pages

Configure GitHub Pages to publish from the repository's `docs` folder. The site
is then available under `/DragNDrop/`. Keep Jekyll processing enabled: it
renders the article Markdown to the `.html` permalinks used by Business Central.
Do not add `.nojekyll`.

`docs/404.html` is at the root of the published site and serves as its custom
404 page.

## Local preview

From `docs`, run:

```powershell
python -m http.server 8000
```

Then open `http://localhost:8000/`. The dynamic landing pages load Markdown
directly from this server. To test the `.html` article permalinks, use GitHub
Pages or a local Jekyll server, because those routes are generated from the
article front matter.
