---
updated: 01. jan. 2027
---

# Specification – DragNDrop Online Help

## Purpose

Provide localized, page-specific help for the DragNDrop Business Central app.
The Markdown source is stored under `docs`; GitHub Pages/Jekyll
publishes each article to the URL referenced by the AL page object.

The site also has lightweight localized landing pages. Shared JavaScript and
CSS power those pages, while direct Business Central help links go straight to
the localized article.

## Microsoft Business Central integration

The app manifest defines the Marketplace help URL, the context-sensitive help
base URL, and the supported locales:

```json
{
  "help": "https://larsamadsen.github.io/DragNDrop/en-US/",
  "contextSensitiveHelpUrl": "https://larsamadsen.github.io/DragNDrop/{0}/",
  "supportedLocales": [
    "en-US",
    "da-DK"
  ]
}
```

Business Central substitutes the user's locale for `{0}`. Each AL page sets
`ContextSensitiveHelpPage` to a topic filename relative to that locale's help
base. For example, `calendar-view.html` resolves to:

```text
https://larsamadsen.github.io/DragNDrop/en-US/calendar-view.html
https://larsamadsen.github.io/DragNDrop/da-DK/calendar-view.html
```

The `help` manifest field is a static general/app help link; context-sensitive
routing uses `contextSensitiveHelpUrl` and `supportedLocales`.

### Page-to-topic mapping

| AL page object | Object ID | `ContextSensitiveHelpPage` |
| --- | ---: | --- |
| Calendar Role Center | 50108 | `calendar-role-center.html` |
| Calendar List | 50100 | `calendar-list.html` |
| Calendar Card | 50101 | `calendar-setup.html` |
| Calendar View | 50102 | `calendar-view.html` |
| Calendar Audit List | 50103 | `calendar-audit-history.html` |
| Calendar Availability List | 50104 | `calendar-availability.html` |
| Calendar Task Cues | 50105 | `calendar-task-cues.html` |
| Calendar Task List | 50107 | `calendar-task-list.html` |

For every mapping, each supported locale must contain a Markdown source file
with the same basename. Its `permalink` must be the full output path for that
locale and topic, for example:

```yaml
---
title: Calendar View
permalink: /en-US/calendar-view.html
---
```

Keep the topic filename and permalink suffix aligned with the AL property.
The `.html` permalinks remain available for Business Central context-sensitive
help. Navigation inside the website uses the locale landing page to load the
Markdown source through the shared renderer.

## Current folder structure

```text
docs/
├── index.html                 # Selects the last supported locale or en-US
├── 404.html                   # Help-site error page
├── default.txt                # Optional key:value defaults for the viewer
├── readme.md                  # Setup and local preview
├── spec.md                    # This specification
├── css/
│   └── style.css              # Shared landing-page styles
├── script/
│   ├── functions.js           # Locale, menu, and Markdown loading
│   └── MarkdownParser.js      # Local Markdown parser
├── en-US/
│   ├── index.html             # English landing page
│   ├── about.html             # English external about-page redirect
│   ├── IndexMD/
│   │   ├── index.md           # English landing-page content
│   │   └── menu.md            # English navigation
│   └── calendar-*.md          # Eight English help articles
└── da-DK/
    ├── index.html             # Danish landing page
    ├── IndexMD/
    │   ├── index.md           # Danish landing-page content
    │   └── menu.md            # Danish navigation
    └── calendar-*.md          # Eight Danish help articles
```

The locale folder names and casing must exactly match `supportedLocales`.
Each locale must have the same set of Business Central help-topic files.

## Landing page behavior

The root `index.html` reads the saved locale from `localStorage`. Only locales
listed by the site (`en-US`, `da-DK`) are accepted; otherwise it opens `en-US`.
The language landing page records the selected locale and loads shared scripts,
styles, menu Markdown, and landing-page Markdown.
Every Markdown file under `docs` starts with YAML front matter and an `updated`
date formatted like `01. jan. 2027`. Before rendering Markdown, `functions.js`
removes the front matter so metadata is not shown as page content.

Each locale's `index.html` defines:

```html
<script>window.CONTENT_PATH = './IndexMD/';</script>
<script src="../script/MarkdownParser.js"></script>
<script src="../script/functions.js" defer></script>
<link rel="stylesheet" href="../css/style.css">
```

It also provides `nav#mainmenu` and `main#content` for the shared script.
`functions.js` tries the source `.md` first on localhost and the Jekyll-rendered
`.html` first on the published site, then tries the alternate extension. This
keeps local HTTP previews and GitHub Pages from making an expected 404 request.
Website article links use `index.html?src=<topic>.md&view=article`. The
`view=article` route resolves the topic from the locale folder instead of
`IndexMD`, then renders it in `main#content`. Menu and article links should use
this route so navigation stays inside the Markdown viewer; the `.html`
permalinks are reserved for direct Business Central help URLs.
`default.txt` is fetched as a raw text file and is not processed as Markdown.

The language menus link to the other supported locale using a relative path
(for example, `../da-DK/index.html`). Links to the app articles use the
matching topic filenames.

## Optional company-content routing

`functions.js` retains optional routing for company-specific Markdown content:

| Parameter | Meaning |
| --- | --- |
| `title` | Company folder name, normalized to lowercase |
| `src` | Content filename; defaults to `index.md` |
| `subject` | Relative path to an article within the company folder |

When `src=ToC.md` and `title` is supplied, the viewer loads
`{company}/ToC.md`, or `{company}/{subject}` when `subject` is supplied. No
company content folders are currently part of the DragNDrop help structure;
the current product help consists of the localized articles listed above.

## Adding a supported locale

1. Add the locale code to `app.json` `supportedLocales`.
2. Add the exact locale folder under `docs/`.
3. Add that locale's `index.html`, `IndexMD/index.md`, and `IndexMD/menu.md`.
4. Translate every `calendar-*.md` article while keeping its topic basename and
   matching locale-specific permalink.
5. Add the locale to the allowlist in the root redirect and `404.html`.
6. Verify all article links and AL topic mappings for the new locale.

## GitHub Pages and local validation

Configure GitHub Pages to publish from the repository's `docs` folder. This
makes its contents available at the site root. Keep Jekyll enabled: it converts
the article Markdown into the `.html` routes used by
`ContextSensitiveHelpPage`. `docs/404.html` is at the published root and serves
as the site's custom 404 page.

For a local landing-page preview, run `python -m http.server` from
`docs`. The dynamic viewer can read source Markdown through its
fallback. To verify Business Central article URLs locally, run a Jekyll build
or test the published GitHub Pages site.

## Verification requirements

- `app.json` parses and lists only locales with complete article sets.
- Every `ContextSensitiveHelpPage` value has a matching Markdown topic in each
  supported locale.
- Each topic's `permalink` matches the locale URL base and AL topic filename.
- Relative Markdown links resolve to an article in the same locale.
- Both landing pages load their scripts, CSS, menu, and localized content.
- GitHub Pages is built with Jekyll and publishes from the `docs` folder.
