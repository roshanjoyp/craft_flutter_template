# Landing page (static, SEO)

`index.html` is the production marketing page for the CRAFT site. It exists
because Flutter web renders to canvas — crawlers see no text and CanvasKit
hurts Core Web Vitals — so the marketing content must live in crawlable
static HTML (roadmap Phase 9, "SEO split", decided 2026-07-14).

It is a single self-contained file: no external fonts, scripts, stylesheets,
or JavaScript at all. Design derives from
`docs/design/configurator_mockup.html` (the approved v0.4 design study) and
uses the same tokens documented in `docs/design/README.md`.

## Deployment layout

| Path | Serves |
| :--- | :--- |
| `/` | this `index.html` (plus `og-image.png`; the favicon is inline) |
| `/demo` | the Flutter web build of the template app itself — the project's live demo |

The "Get started" CTAs point to the GitHub repository. Projects are
generated locally (`dart run tool/setup_ui.dart`), so there is no hosted
configurator to deploy.

The demo is built from the repo root with
`flutter build web --base-href /demo/` — the plain `lib/main.dart` entry, so
it runs the dev flavor on stub services and needs no Firebase or RevenueCat
configuration. The page has **no demo links** until a demo is actually
deployed (removed 2026-12-03); add them back to the nav, hero, and bottom CTA
when it is. Rebuild and redeploy it whenever the template's UI changes.

## Deploying

`.github/workflows/landing_pages.yml` publishes `index.html` and
`og-image.png` to GitHub Pages at
<https://roshanjoyp.github.io/craft_flutter_template/> on every push to
`main` that touches `landing/` (or by hand from the Actions tab). One-time
setup: repo **Settings → Pages → Source: GitHub Actions**.

- **Favicon:** inline SVG in the `<head>`, so the page still makes zero
  extra requests.
- **Social image:** `og-image.png` (1200×630). It quotes the coverage and
  module numbers, so re-render it if they change.
- **Custom domain:** add it under Settings → Pages, then replace the
  `roshanjoyp.github.io/craft_flutter_template/` URL in the `<head>`
  (canonical, `og:url`, `og:image`, `twitter:image`, JSON-LD).

## Keeping it honest

The copy states checkable facts: 4 optional modules
(`generator/lib/src/module_registry.dart`), 268 tests covering 100% of
Claude-written code (`dart run tool/coverage.dart`, which excludes `*.g.dart` /
`*.freezed.dart` and honours the `coverage:ignore` markers; README feature
matrix), 12 verified module combinations
(`dart run craft_generator:verify_matrix --tier full`). The "What 100%
counts" section lists every exclusion: 345 generated lines, 47 marked
source lines, and 98.8–99.6% in generated apps without Firebase. If any of
those numbers change, update the metrics row, the meta/JSON-LD descriptions,
the "Why this one" / "In every project" / "What 100% counts" sections here
too. Last checked 2026-12-03.

This directory is product-internal: `generator/lib/src/staging.dart` denies
`landing/` so it never ships inside generated project zips.
