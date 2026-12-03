# Local Setup UI + Open-Source Pivot — Plan

_Created: 2026-12-03 — status: steps 1–5 implemented 2026-12-03; step 6 (pre-public) open — see roadmap Phase 10_

## Decision

CRAFT is no longer a paid product; it becomes a **public, MIT-licensed
template**. People who clone it choose their app's name, package and modules
on a **local web page (`setup.html`)** instead of a CLI. They click
**Generate** and get a new project on their own machine. There is no hosted
backend and no payment step.

Why: most users now build with AI coding tools ("vibe coding") and expect a
clean UI, not a list of CLI flags. The existing generator pipeline
(`craft_generator`) already does the real work and is covered by the drift
guards and the verify matrix. The page is a thin front end to it.

## User flow

```
git clone … && cd craft
dart run tool/setup_ui.dart        # one command
  → browser opens http://127.0.0.1:<port>/?t=<token>
  → fill in name / package / description, pick modules, choose checks
  → Generate → live progress log → "Done: ../my_app"
  → Open folder · Download zip · Copy "flutter run" · Copy AI-agent prompt
```

## Architecture

| Piece | Location | Role |
| :--- | :--- | :--- |
| Launcher | `tool/setup_ui.dart` (root, `dart:io` only) | Runs `dart pub get` in `generator/`, then starts the server and opens the browser |
| Server | `generator/bin/setup_ui.dart` + `generator/lib/src/setup_server/` | `dart:io` `HttpServer` on 127.0.0.1 only; serves the page and a JSON API |
| Page | `generator/web/setup.html` | A single file with no external requests. Visual design taken from the `#configure` section of `docs/design/configurator_mockup.html` |
| Catalogue | `generator/lib/src/module_catalogue.dart` | User-facing copy for each module (name, group, description, setup steps, file list), moved here from `configurator/` |
| Pipeline | `generator/lib/src/pipeline.dart` | Unchanged core, with additions listed below |

**One source of truth:** the page renders modules from `GET /api/catalogue`
and never keeps its own copy. A drift test checks that every `kModules` id
has a catalogue entry and that `requires` and `pubspecDeps` match.

### API

| Route | Purpose |
| :--- | :--- |
| `GET /` | `setup.html` |
| `GET /api/catalogue` | Modules (with requires-relations), validation rules, default output dir |
| `POST /api/generate` | Body has the same shape as `config.json`, plus `outDir`, `gate`, `zip`. Validated by `GeneratorConfig.fromJson`; returns `{jobId}` or a field error |
| `GET /api/jobs/<id>/events` | Server-Sent Events: one event per log line, then `done` or `failed` |
| `GET /api/jobs/<id>/zip` | Zip download, when one was requested |
| `POST /api/open` | Opens the output folder (`open` / `xdg-open` / `explorer`) |

### Pipeline changes (`craft_generator`)

1. **Progress callback.** `generate(..., onLog: (String line) {})`, so the
   server can stream progress. The pipeline is fully synchronous
   (`Process.runSync`), so the server runs each job in an `Isolate` and
   forwards log lines through a `SendPort`. This avoids an async rewrite of
   tested code.
2. **Folder output.** Add `OutputKind.folder`: copy the gated staging tree
   to `outDir`, applying the same denylist as `writeProjectZip`. The zip
   stays available as an extra.
3. **Remove the commercial license swap** (step 2). The generated project
   keeps the MIT `LICENSE`, which MIT requires.
4. **Project README** (finding #5): replace CRAFT's README with a short
   generated one covering the app name, enabled modules, setup docs for
   those modules, and `flutter run`.
5. **Deny `tool/setup_ui.dart`** in staging so generated apps don't carry
   the template launcher.

### Safety (local server, but still a server)

- Bind to `127.0.0.1` only, on a random free port.
- A random session token is passed in the opened URL. Every `/api/*` call
  must send it, and the `Host` header must be `127.0.0.1:<port>`. This
  blocks other websites from triggering generation, including through DNS
  rebinding.
- `outDir` must not exist yet and must not be inside the template.
- One job at a time. The server shuts down after the browser has been idle
  for 30 minutes, or on Ctrl-C.

### Page behaviour

- Fields: app name, package id (derived from the name, editable),
  description, output folder (default `../<snake_name>`).
- Modules: checkboxes. Selecting a module that needs another (push needs
  firebase) selects that one too, and the page explains why. Presets: Minimal,
  Firebase, Everything.
- Live preview tabs (files, pubspec, setup steps), ported from the mockup's
  logic.
- Checks: **Quick** (analyze, the default, about 1 minute), **Full** (adds
  tests), **None**.
- Validation shows inline, using the same rules as `GeneratorConfig`. The
  server re-validates every request.
- A failure shows the failing step's output and the path of the staging
  folder kept for inspection.

## Open-source cleanup (same effort, separate commits)

- [ ] Delete `LICENSE_COMMERCIAL.md` and update its drift test
      (`template_integrity_test.dart:151`)
- [ ] README: remove the Gumroad/CodeCanyon/Envato license section; make
      "Getting started" lead with `dart run tool/setup_ui.dart`; keep the
      CLI as the scripted/agent path
- [ ] Replace "buyer" wording in `generator/`, `setup/`, `guide/` and the
      landing page
- [ ] CHANGELOG entry for the pivot
- [ ] Landing page: point the CTAs to the GitHub repo instead of `/configure`
- [ ] Roadmap: replace Phase 7 (paid listings) and the open Phase 9 items
      (Cloud Run, payments) with an open-source launch plan
- [ ] CLAUDE.md: replace the stale "setup.sh (Node.js)" section in §11; add
      `generator/web/setup.html` to the §13 exceptions (single-file page by
      design, like the mockup)
- [ ] Add CONTRIBUTING.md and issue templates; turn on the GitHub
      "Template repository" setting (you do this)

## Before the repo goes public (you decide each item)

- [ ] Move out of `docs/`: the job posting
      (`plugin_promotions_job_posting.md`) and `PLUGIN_POS_HANDOFF.md`.
      Optionally start the public repo from a fresh history.
- [ ] Scan the full git history for secrets (API keys, `google-services`
      files, RevenueCat keys)
- [ ] Flip the repo to public (only you can do this)

## Tests

- Server: catalogue shape; token/Host rejection; bad config → 400 with the
  field name; outDir already exists → 409; full job on `--gate none`
  produces a folder (and a zip when asked).
- Pipeline: folder output matches the zip contents; the generated README
  lists only enabled modules; no `LICENSE_COMMERCIAL.md` reference remains.
- Drift guard: catalogue matches `kModules`.
- Manual: headless-browser smoke test of the page (Playwright), with one
  quick-tier generation through the UI.
- Afterwards: `verify_matrix --tier quick` stays green.

## Order of work

1. Pipeline: `onLog`, folder output, README generation, license-swap
   removal, catalogue move, plus tests
2. Server and API, plus tests
3. `setup.html`, ported from the mockup's configure section
4. Launcher, README Getting started, CLAUDE.md updates
5. Open-source cleanup commits
6. Pre-public checklist (with you)

## Open decisions

1. **Flutter configurator (`configurator/`, about 2,700 lines).** It
   duplicates `setup.html` once that exists. **Recommendation: delete it**
   after step 3 lands, and move the catalogue drift guard to the generator.
   Alternative: keep it as a hosted demo, but that means maintaining two UIs.
2. **Command name.** `dart run tool/setup_ui.dart` is proposed. The
   existing `dart setup/setup.dart` (rename in place) stays for people who
   only want a rename.
3. **App icon upload** in the page (using `setup.dart`'s branding step):
   proposed as a follow-up, not v1.
