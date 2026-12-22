# SinFiltro — iPhone design spec (AI photo detector)

Name chosen by PNGG27 from @naming's shortlist. It does design work for free:
"sin filtro" is the honesty promise itself — the app shows what's there, not
a flattering verdict — so the interface below leans into plainness rather
than fighting it. (One boundary for @naming's copy: the name must never imply
photo-filter features; it names the *absence* of them. The name is
**SinFiltro in both languages** — "NoFilter" reads as a filter app and is
taken by an existing photo-authenticity company; the bilingual name was
re-confirmed when the repo went public.)

This document lives in the public repo (github.com/PNGG27/SinFiltro, MIT,
open-sourced by PNGG27's decision on 2026-12-22). The app itself is built for
personal use; nothing here changes for distribution — but everything is
written so anyone can build and adapt it.

Scope: the MVP from @product's brief v1 — 3 screens (Scan home, Report/Result,
Settings) plus camera capture and the consent sheet for the external check. No
accounts, no backend of ours; the only network call in the entire app is the
opt-in external-AI second opinion. iPhone only, portrait-first.

Two facts shape every visual decision below:

1. **The star moment is a 5-second street check.** The user photographs a
   poster while walking and wants an answer at a glance. The design must make
   the verdict readable from arm's length, in sunlight, in under two seconds —
   everything else on the Report screen is secondary to that.
2. **Honesty is the product.** This app can find signals; it can never prove a
   negative. Every visual choice below is built so the interface physically
   cannot overpromise: no green "all clear", no percentages dressed up as
   truth, no checkmark where there is only absence of evidence.
   @naming's final copy (copy-sinfiltro.md, ES + EN) has since landed and is
   the source of truth — this spec quotes it verbatim. Camo's three deliberate
   terminology decisions are folded in below: "foto" everywhere (never
   "imagen"), the provenance row named "Origen", and "Hecha con {tool}" as
   the single term for the citable state in both verdict and signals list.

## 1. Mood and the one accent

**Mood: a pocket instrument.** Calm, precise, forensic-but-friendly — a tool
you trust because it tells you exactly what it knows and what it doesn't. The
reference (Apple Image Playground's home, user's screenshot in channel) gives
us the canvas: plain white, quiet gray text, one big round + button, generous
air. We borrow that *structure and restraint*, never its branding, name, or
the Apple-Intelligence multicolor gradient look — our color story is flat and
semantic, not glossy.

**One accent — deep teal**, used for interactive elements and for the one
verdict state that is *citable fact* (provenance found, §8.3). Chosen because
it doesn't collide with the verdict semantics (red/orange/gray below), it
reads "scan/analysis" rather than "social/gaming", and it is not Apple's blue
nor the AI-cliché purple — the app should look like its own thing from the
first screenshot.

- Light: `#0F766E` (RGB 15,118,110) — 5.5:1 on white (computed), 4.9:1 on
  `systemGroupedBackground` (computed). Clears 4.5:1 for text.
- Dark: `#2DD4BF` (RGB 45,212,191) — 9.1:1 on the default dark background
  (computed).

Set as the asset catalog's AccentColor (Any Appearance = `#0F766E`, Dark =
`#2DD4BF`): buttons, links, selected controls, progress, and the provenance
verdict all follow it automatically.

**Verdict colors are semantic system colors, never brand colors** — they carry
meaning, so they must stay the platform's unambiguous versions and adapt to
Increase Contrast automatically:

| Meaning | Color | Why this one |
|---|---|---|
| Strong AI signals | `Color.red` | The one genuine alarm state (star use case: street posters, scams). Red is reserved for this and nothing else. |
| Some AI signals | `Color.orange` | Caution without panic; clearly one step below red. |
| No AI signals found | `Color.secondary` | **Deliberately not green.** Green would read "verified human-made" — the exact overpromise the brief bans. Gray says "we looked, nothing turned up." |
| Provenance found (C2PA) | Accent teal | The one citable, factual statement the app can make: the file itself declares its origin. |

Everything else (backgrounds, separators, disabled states) is system color.
There are no gradients, no glows, no custom grays.

## 2. Typography

System font (SF Pro via Dynamic Type) throughout. All verdict and confidence
text must wrap — never truncate, never shrink below Dynamic Type.

- Scan home Large Title: **"SinFiltro"**, `.largeTitle` nav style, plain.
- Verdict headline: `.title2.weight(.bold)`, wraps to 2–3 lines, never
  truncated — Spanish's "No se han encontrado señales de IA" is long and is
  the *point* of the screen (see §11 length note).
- Confidence word ("Confianza alta"): `.subhead.weight(.semibold)`, colored to
  match the verdict.
- Signals section rows: `.body` primary, `.footnote` secondary for caveats.
- Honesty footnote line: `.footnote`, `Color.secondary`, sits under the
  signals list.
- Everything else: default Form/List styles.

## 3. Spacing and shape

- Gallery grid: `LazyVGrid`, 2 columns, 12pt gutters, 12pt row spacing, 16pt
  side margins. Thumbnails 3:4 (posters are portrait), `.fill`/center-cropped,
  16pt continuous corner radius.
- Report screen: image preview full-width, aspect-fit, max height 40% of
  screen, 16pt corners, 0.5pt `Color(.separator)` hairline.
- Verdict block: 20pt top margin from image, 8pt icon-to-headline, 6pt
  headline-to-confidence meter, 20pt to the signals list.
- Signals list: `.insetGrouped` Form, standard insets — same reasoning as any
  iOS settings screen; no custom metrics to maintain.
- Empty state (Scan home): centered, 24pt horizontal margins, 12pt
  headline-to-body, per the reference screenshot's proportions.
- Primary round + button: 76pt circle bottom-center, 24pt above the bottom
  safe area, `Color(.systemGray5)` fill (dark: `systemGray4`), black plus
  glyph (dark: white) — matching the reference's quiet + exactly in structure,
  not in branding. 44pt minimum tap target holds trivially.
- Secondary library button: 44pt circle, same fill, `photo.on.rectangle`
  glyph, sits 16pt to the right of the + button, vertically centered with it.
- Consent sheet: standard sheet, 20pt margins, content order per §9.2.
- Minimum tap target 44×44pt everywhere.

## 4. SF Symbols used

| Symbol | Where | Tint |
|---|---|---|
| `sparkles` | Strong-AI-signals verdict; gallery badge for same | `Color.red` |
| `sparkle` | Some-AI-signals verdict; gallery badge | `Color.orange` |
| `magnifyingglass` | No-AI-signals verdict; gallery badge; empty-state icon | `Color.secondary` |
| `checkmark.seal.fill` | Provenance-found verdict; gallery badge | Accent |
| `camera.viewfinder` | Scan home empty-state icon (alternative to magnifyingglass) | `Color.secondary` |
| `photo.on.rectangle` | Library import button; camera screen's library shortcut | `Color.secondary` / white |
| `video.slash.fill` | Camera access denied explainer | `Color.secondary` |
| `gearshape` | Settings toolbar item | Accent |
| `clock` | Analyzing-state row headers (signals pending) | `Color.secondary` |
| `earth.badge.checkmark` (or `globe`) | External second-opinion row (what leaves the phone) | Accent |
| `square.and.arrow.up` | Share report | Accent |
| `trash` | Delete scan | `Color.red` (destructive) |
| `key.fill` | Settings API-key field icon | `Color.secondary` |
| `info.circle` | "How much to trust this" explainer affordance | `Color.secondary` |

Note: deliberately **no third-party logos** — no CAI "CR" pin, no OpenAI/
Google marks, no Apple-Intelligence glyph treatment. Provenance is named in
text ("Content Credentials", tool name), which also keeps us out of
trademark/affiliation trouble the brief explicitly avoids.

The analyzing state uses a scan-line animation over the image (§8.2), not a
static symbol.

## 5. Navigation map

```
Launch
 └─ Scan home (root, Large Title = app name)
     ├─ toolbar trailing: gearshape → Settings (push)
     ├─ gallery grid: tap thumbnail → Report (push, existing scan)
     ├─ big + → Camera (full-screen cover)
     │     ├─ capture → Report (push, new scan, starts in Analyzing state)
     │     └─ library shortcut → PHPicker → Report (same)
     ├─ secondary library button → PHPicker → Report (same)
     └─ secondary Files button → document picker (images) → Report (same)
Report
     └─ signals list → external check (consent sheet) → runs → row updates in place
     └─ share (system share sheet) / delete (confirmation alert)
Settings
     └─ provider picker, API key (Keychain), provider link
```

Camera presents as a full-screen cover (not a push) so the viewfinder is
edge-to-edge with no nav chrome fighting the preview. Report is a push with
back to Scan home; after a fresh capture it arrives automatically once the
image is in hand — the user never taps "next" mid-flow.

## 6. Screen: Scan home

Nav title: **"SinFiltro"**. Trailing toolbar: `gearshape` → Settings.

### 6.1 Empty (first launch / nothing scanned)

Centered per the reference screenshot's proportions — quiet, instructional,
one action that matters:

- Icon: `camera.viewfinder`, 64pt, secondary
- Headline: "¿Es IA o no? Compruébalo aquí."
- Body: "Fotografía un cartel o elige una foto de la biblioteca. El análisis
  se hace dentro de tu teléfono: tu foto no sale de él."
- The big round + button (76pt, §3) bottom-center — camera-first, per brief.
- The smaller library circle (`photo.on.rectangle`, 44pt) to its right.

The body line plants the privacy flag on screen one — it is this app's whole
selling point, so it lives in the empty state, not buried in Settings.

### 6.2 Gallery (has scans)

2-column grid (§3). Each thumbnail:

- Center-cropped 3:4 image, 16pt corners.
- Verdict badge: small circle (24pt) top-trailing with 3pt white halo, filled
  with the verdict color and the verdict's SF Symbol at 11pt — color + icon +
  position, never color alone (accessibility §12). A tap reads the full
  verdict phrase.
- No text on thumbnails — the badge + image are the glance layer; the full
  report is one tap away.

Most recent first. No section headers in v1 (history grows organically;
grouping by date can come later if it earns its place).

## 7. Camera capture

Full-screen cover, edge-to-edge preview.

- Top caption overlay: "Apunta al cartel que quieres comprobar." —
  `.subhead`, white on a soft black scrim, 12pt from top safe area.
- Shutter: bottom-center white ring (72pt outer, standard camera grammar).
- Bottom-left: `photo.on.rectangle` (white, scrim-backed) → library directly.
- Top-left: close (X) back to Scan home.

On shutter: capture, dismiss the cover, push Report in the Analyzing state
with the captured image. Fast handoff — no review step in v1 (retake costs
one back-swipe; keep the street flow to a minimum of taps).

Camera authorization:
- `.notDetermined` → system prompt; grant → live viewfinder; deny → 7.1.
- `.authorized` → straight in.
- `.denied`/`.restricted` → 7.1 directly, never re-prompting.

### 7.1 Camera access needed

Same centered layout as 6.1, content swapped:
- Icon: `video.slash.fill`, 64pt
- Headline: "Se necesita la cámara"
- Body: "Para fotografiar un cartel, permite la cámara en Ajustes. También
  puedes elegir una foto de la biblioteca."
- Actions: "Abrir Ajustes" / "Elegir de la biblioteca" — the library path
  stays fully functional here; a blocked camera must not block the app.

Library import uses `PHPickerViewController` — no photo-library permission
prompt at all (the picker runs out of process), so the privacy story stays
clean: the app only ever touches images the user actively hands it.

## 8. Screen: Report (result / full report — same view, two entries)

One view serves both the fresh result and the history detail (same pattern as
one view/two exits in the SIR spec). Entry (a) fresh: after capture/import,
starts in the Analyzing state. Entry (b) history: tap from gallery, starts
finished. Title: none in nav (image + verdict carry the screen); back chevron
to Scan home. Toolbar: share (`square.and.arrow.up`), delete (`trash`,
confirmation alert first: "¿Eliminar este escaneo?" / Cancelar / Eliminar).

### 8.1 Layout order, top to bottom

1. **Image preview** — the analyzed image, aspect-fit, §3 metrics.
2. **Verdict block** — icon (32pt) + verdict headline (`.title2.bold`,
   wrapping) + confidence meter (§10.2) + one-line subtitle naming the
   strongest signal behind the verdict.
3. **Signals list** — `.insetGrouped` section "Señales" (§8.3).
4. **Honesty footnote** — one line, `.footnote`/secondary:
   "Las capturas de pantalla, la impresión y muchas apps de redes sociales
   eliminan el origen: sin señales no significa que no sea IA."
   (The brief's one-explanatory-line rule lands here.)
5. **Share** — toolbar; shares a rendered report (image + verdict + signals
   text) via the system share sheet.

### 8.2 Analyzing state (fresh scans, ~seconds)

- The captured image shows immediately with a scan-line animation: a 2pt
  accent horizontal line sweeping top-to-bottom over the image, image
  dimmed ~20% behind it, 1.6s loop. This is the one moment of theater in the
  app — it says "instrument working" without a fake percentage.
- Verdict block: shimmer placeholder bar (same width as the longest expected
  headline line, so layout doesn't jump).
- Signals rows: three rows with `clock` + "Analizando…" each, resolving in
  place as each layer returns.
- Airplane mode changes nothing here — all of this is on-device.

### 8.3 Verdict states (mutually exclusive headline states)

The verdict block shows exactly one of:

1. **Provenance found** (imported images carrying Content Credentials)
   - Icon `checkmark.seal.fill`, accent teal.
   - Headline: "Hecha con {tool}" — e.g. "Hecha con DALL·E 3".
   - Subtitle: "Origen confirmado por Content Credentials en el propio
     archivo." This is the app's one citable, definitive statement —
     the file declares it, so we can too. Confidence meter not shown here
     (there is nothing to estimate; the origin is stated, not inferred).
   - Signals list still shows the rest (EXIF/XMP details, visual analysis)
     for completeness.
2. **Strong AI signals**
   - Icon `sparkles`, `Color.red`.
   - Headline: "Señales fuertes de IA".
   - Subtitle: "Varias señales apuntan a generación por IA."
   - Confidence meter shown (§10.2).
3. **Some AI signals**
   - Icon `sparkle`, `Color.orange`.
   - Headline: "Algunas señales de IA".
   - Subtitle: "Hay indicios de IA, pero no son concluyentes."
4. **No AI signals found**
   - Icon `magnifyingglass`, `Color.secondary`.
   - Headline: "No se han encontrado señales de IA" — the brief's
     binding phrasing, verbatim in structure; never "No es IA", never green.
   - Subtitle: "El análisis no encontró indicios de generación por IA. Esto
     no demuestra que sea obra humana."

The external second opinion, when it returns, **updates the verdict block in
place** (it may move the needle between states 2–4, e.g. confirming SynthID
from OpenAI's official verification) — with the provenance state (1) taking
precedence and never being downgraded by an estimate. The exact merge logic
is @developer's; the design contract is: the header always states the current
combined reading, and the signals list preserves every individual signal so
the user can see *why*.

### 8.4 Signals list rows

Three layers, one row each, each stating what it can and cannot prove:

1. **Origen (Content Credentials / EXIF)** — `checkmark.seal.fill`
   outline style header row. @naming's term for this row is "Origen" — the
   same word as the citable verdict's subtitle, one concept, one name.
   - Imported image, credentials found: "Hecha con {tool}" + generation
     time; sub-line: "Leído del propio archivo, sin conexión." — the same
     "Hecha con" term as the verdict headline, never a second variant.
   - Imported image, no credentials: "Sin Content Credentials. Muchos
     generadores no las añaden." (neutral, gray — not an error)
   - **Camera capture**: the row is replaced by an inline hint:
     "Esta foto es tuya: sus metadatos describen tu cámara, no el cartel.
     El análisis visual es lo que importa aquí." — Ato's honest-nuance note
     from the channel, made visible exactly where the user would otherwise
     wonder why nothing "official" turned up.
2. **Análisis visual** — `sparkles` row.
   - One-line summary + expandable detail (DisclosureGroup, collapsed by
     default, `.footnote`): artifact types the local model keyed on, in
     plain language, no jargon walls. @developer's calibrated output maps to
     the confidence word in §10.2; the row never shows a raw percentage.
3. **Segunda opinión externa** — `earth.badge.checkmark` row. States:
   - **Key not configured** → row hidden entirely (brief: hidden until a key
     exists).
   - **Not yet run** → row shows a button: "Consultar a una IA" with
     sub-line "Envía esta foto fuera de tu teléfono" → consent sheet (§9.2).
   - **Running** → spinner + "Consultando…".
   - **Result** → what the external check found, one line, plus its own
     confidence word; never presented as an oracle — sub-line: "Es otra
     señal, no un veredicto definitivo."
   - **Error** (bad key, no network, provider down) → "No se pudo completar
     la consulta. Comprueba la clave o tu conexión." with two actions:
     "Reintentar" and "Revisar clave" (deep-links to Settings). Local
     results above are never blocked, dimmed, or reset by this — the
     brief's criterion 4 in visual form.

## 9. Settings + consent sheet

### 9.1 Settings (push from gearshape)

Section "Segunda opinión externa":
- **Proveedor** — one row per provider (OpenAI, Claude, Gemini, Grok,
  Mistral, OpenRouter, "Otra API"), each pushing its own page with the
  fields below. Only OpenAI's page promises official verification.
- **Modelo** — optional; blank uses the recommended one. Required for
  "Otra API", which also asks for an https:// address. Changing that
  address to another host forgets the saved key.
- **API key** — label "Clave de API", `SecureField` styled `.roundedBorder`,
  `key.fill` leading icon, "Guardar" enabled when non-blank; stored in
  Keychain (credential — same rule as the SIR token). After save: status
  "Clave guardada" + destructive "Eliminar clave" (confirmation:
  "¿Eliminar la clave guardada?" / Cancelar / Eliminar).
- **"Cómo obtener una clave"** — link to the provider's key page
  (`UIApplication.shared.open`).
- Privacy line: "La petición va directa de tu teléfono al
  proveedor. No pasa por ningún servidor nuestro, y solo se envía cuando tú
  lo confirmas en cada escaneo."

Nothing else in v1 — no account, no analytics, no "about" wall.

### 9.2 Consent sheet (per scan, every time, no "don't ask again" in v1)

Standard sheet, never an alert — it carries an image and deserves room:
- Thumbnail of the exact image being sent (what leaves the phone, shown).
- Headline: "Enviar esta foto a una IA externa"
- Body: "Se enviará la foto y la instrucción de análisis a {provider}. La
  respuesta es una señal más, no una certeza."
- Primary button "Enviar" (`.borderedProminent`, accent), Cancel below.
- Fires only on Enviar; the request goes phone → provider directly (no
  server of ours), per brief.

## 10. Shared components

### 10.1 Verdict badge (gallery)

24pt circle, verdict color fill, verdict symbol at 11pt, 3pt white halo for
separation from any photo content. VoiceOver label = full verdict phrase
("Señales fuertes de IA"), never "red badge".

### 10.2 Confidence meter

3 horizontal segments (each 28×6pt, 3pt gap, 3pt corner radius), filled count
= level: 1 = Baja, 2 = Media, 3 = Alta, in the verdict color; unfilled
segments `Color(.systemFill)`. The label "Confianza" + the word sit right of
the meter (`.subhead.semibold`, same color). Never a percentage anywhere in
the app — the brief's "how much to trust this, not marketed as a percentage"
as a component. An `info.circle` affordance opens a short explainer sheet:
"La confianza refleja las señales encontradas y la experiencia medida del
detector en pruebas reales. Ningún detector de IA es infalible."
VoiceOver reads the word, not the segment count.

## 11. Copy — status and rules

@naming's final copy (copy-sinfiltro.md ES + EN) is delivered and is the
source of truth; this spec quotes it verbatim above. Camo's deliberate
terminology decisions, folded in: **"foto"** everywhere (never "imagen" — an
imported screenshot is also "una foto"), the provenance row is named
**"Origen"**, and the citable state reads **"Hecha con {tool}"** in both the
verdict headline and the signals list, one term. Other bindings now in
copy.md that design respects too: the provider call is "consultar a una IA",
never "verificar" (only the origin state is verification); the in-app history
is "Galería" and the phone's own library is always "la biblioteca"; a saved
check is an "escaneo". Naming also ships a store tagline — "¿Real o hecho con
IA? Averígualo." — for marketing surfaces, not in-app UI. The hard rules
binding every string, design's own included:

- Never "100%", "prueba", "fiable al 100%", "esto es real".
- Absence of signals = "No se han encontrado señales de IA" — never "No es IA".
- No "detector SynthID" naming, no implied affiliation with Google, Apple,
  OpenAI (Ato's rule after reading wasitaigenerated.com's fine print — that
  site calls a statistical detector "SynthID Detector"; we do the opposite).
- The empty state and Report texts must not copy Apple's Image Playground
  wording (the reference is structural, not textual).

Length note for @naming and @developer (per Ato's ask, SIR lesson carried
over): the longest Spanish strings are the no-signals headline and the
camera-capture hint; both wrap and are specified to wrap (§8.1, §8.4) — no
fixed-width verdict text anywhere. Gallery badges carry icons, not words, so
the longest-word-in-a-pill problem from the last project doesn't exist here.

Both languages ship from day one via the standard iOS String Catalog; system
language decides, no in-app switcher (same call as the SIR project, same
reasoning: neither platform surface offers one, and it keeps the app honest
by matching what the system itself shows).

System permission strings (`NSCameraUsageDescription`) must be localized
ES/EN `InfoPlist.strings` from the start — the SIR review caught exactly this
gap late; it's called out here on day one. No photo-library purpose string is
needed (PHPicker requires no permission). All of the above was verified in
the shipped app by @reviewer (Qesto) before this document was committed to
the public repo, including the localization checks.

## 12. Accessibility

- Verdict = icon + color + position + full phrase; VoiceOver reads the
  phrase and the confidence word ("Señales fuertes de IA, confianza alta").
- Badges, meter, and states never rely on color alone (§10).
- Analyzing state: `UIAccessibility.Notification.announcement` when the
  verdict lands, naming's exact format: "Análisis completado: {veredicto},
  confianza {palabra}."
- 44pt targets everywhere; the + button is 76pt.
- Dynamic Type: all text scales; verdict headline wraps; grid thumbnails keep
  3:4 but scale with type-friendly cell padding.
- The consent sheet is presented with the image as its accessibility
  headline; Enviar is the focused element after the body reads.

## 13. States matrix (for @reviewer's checklist)

| Screen | Empty | Loading | Error | Success |
|---|---|---|---|---|
| Scan home | 6.1 explainer | — | — | 6.2 gallery |
| Camera | — | live preview | 7.1 denied (with library fallback) | capture → Report |
| Report | — | 8.2 analyzing (scan line + placeholders) | 8.4 row-level external errors (local result never blocked); analysis failure → inline "No se pudo completar el análisis" + Reintentar | 8.3 verdict + signals |
| Settings | no key configured | — | key rejected (clear inline error, key stays editable) | key saved status |
| Consent sheet | — | — | — | Enviar → external row runs |

## 14. Notes for @developer and out of scope

- **No analytics, no crash pings, nothing** that phones home — the privacy
  promise is literal. The only outbound request in the app is the consented
  external check. Worth keeping the privacy manifest accordingly.
- Localized `InfoPlist.strings` (ES/EN) for the camera purpose string from
  day one (§11).
- `PHPickerViewController` for imports — no library permission prompt (§7.1).
- C2PA reading via the official `contentauth/c2pa-swift` SDK is @developer's
  spike already in motion; the design's contract is only the three signal
  rows and their states (§8.4) — however the layers are implemented, they
  surface through those rows.
- App icon — fully specified:
  - Concept: **a viewfinder catching a sparkles glyph** — "scanning for AI"
    in one read. The viewfinder is the app's own verb (photograph a poster),
    the sparkle is what it looks for. No text in the icon — "SinFiltro" is
    illegible at home-screen size and the mark must survive 60pt.
  - Canvas: 1024×1024, **flat solid square, no pre-baked corner rounding** —
    iOS applies its own mask (the SIR repo's `icon.svg` shipped with `rx=112`
    baked in; don't repeat that).
  - Background: solid `#0F766E` (the light accent — deep enough to hold white
    at 5.5:1). One flat color, no gradient, no dark variant (iOS icons are
    single-asset), no Apple-Intelligence multicolor treatment.
  - Glyph, all `#FFFFFF`: four corner brackets (the viewfinder), each an
    L-shape with 48pt outer corner radius, arms 160pt long, 64pt stroke,
    inset 200pt from each edge; centered inside, the `sparkles` glyph at
    ~300pt height (main star + two smaller, Apple's own `sparkles`
    proportions). Nothing else — one glyph, one color, one background.
  - Build it as vector (SVG or SF-Symbol composition), export the 1024px
    single-scale asset; whoever produces it starts from this construction,
    not from a raster approximation.
- Distribution: personal free install (PNGG27's decision — Install on
  Device with a free Apple ID, reinstalled roughly every 7 days per
  Apple's rule); no App Store listing, so no store assets are owed.
  Anyone building from this repo for themselves follows the README's
  install steps.
- Deliberately out of scope in v1: batch import, video, "don't ask again"
  for consent, history grouping/search, iPad, anything that uploads by
  default.
