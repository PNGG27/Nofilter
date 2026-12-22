# Nofilter

Nofilter is an iPhone app that tells you what a photo says about its own
origin — and nothing more. It reads the evidence that travels *inside* the
photo file and reports it honestly, in plain words.

## What it does

- **Provenance reading (C2PA Content Credentials).** If the photo carries a
  signed manifest (for example from a camera or tool that signs its output),
  Nofilter shows the real origin as a citable verdict, like *“Made with …”*.
  Provenance evidence is never downgraded and never shows a confidence meter.
- **Metadata hints.** Software tags and comments embedded by editing tools are
  surfaced as weak, honest hints.
- **Visual analysis.** A set of calibrated statistics on texture, smoothness
  and compression patterns. This is a first version: it can raise or lower
  suspicion, but it is not a neural detector.
- **External second opinion (optional, your key).** Paste
  your own API key for OpenAI, Claude, Gemini, Grok, Mistral or OpenRouter, or
  add any other service compatible with the OpenAI chat format. You can also
  change the model. OpenAI adds its official Content Provenance check; the
  others give a vision-model opinion, which is one more signal, not a verdict.
- **Photos from anywhere on your phone.** Use the camera, your photo library,
  or attach an image from the Files app (iCloud Drive, Downloads…).
- **Gallery, history and sharing.** Every scan is kept on the device with its
  verdict, and reports can be shared as images.
- **Spanish and English**, with an in-app language picker (Automatic follows
  your iPhone; a pick takes effect when the app restarts).

## What it does not promise

- **No detection is infallible.** Any verdict can be wrong in either
  direction.
- **“No AI signals found” never means “this is not AI”.** Absence of evidence
  is not evidence of absence; an AI photo without provenance and without
  detectable traces will honestly report that no signals were found.
- **Confidence is given in words, not percentages.** The app will not pretend
  to a precision it does not have.

## Privacy

Everything runs on your phone. There are no accounts, no analytics and no
network connections of any kind. The single exception is the optional external
second opinion, which uses **your own** API key, asks for your consent on every
scan, and contacts only the provider named in that consent. Keys are stored in
the iOS Keychain.

Location metadata (GPS) in a photo is never read, never displayed, and never
included in a shared report. The app declares a privacy manifest with no
tracking, no collected data types, and only two required-reason APIs
(file timestamps of its own scan folders, and standard local preferences for
your language, model and custom-address choices).

Note, not a bug: the in-app language picker does not govern the iOS camera
permission dialog — that follows the phone's own per-app language setting.

## Building and installing on your iPhone (free)

1. Install [Xcode](https://apps.apple.com/app/xcode/id497799835) (15 or
   later) on a Mac and sign in with your Apple ID in Xcode → Settings →
   Accounts.
2. Download this repository (`Code → Download ZIP`, or `git clone`) and open
   `Nofilter.xcodeproj`.
3. Connect your iPhone by cable and select it as the run destination.
4. In the target’s *Signing & Capabilities*, tick *Automatically manage
   signing* and choose your personal team.
5. Press Run. The first build fetches the
   [c2pa-swift](https://github.com/contentauth/c2pa-swift) package.
6. If iOS says the developer is not trusted: Settings → General → VPN & Device
   Management → trust your Apple ID.

With a free Apple ID the app stops launching after about 7 days; pressing Run
again in Xcode renews it for free.

## Trademarks and affiliation

Nofilter is an independent project and is not affiliated with, endorsed by,
or connected to Apple, Google, OpenAI, or any other provider it can contact. C2PA and Content Credentials relate
to the [Content Authenticity Initiative](https://contentauthenticity.org);
SynthID is a Google technology, detected here only when an official external
check reports it.

## License

[MIT](LICENSE) — Copyright (c) 2026 PNGG27.
The [c2pa-swift](https://github.com/contentauth/c2pa-swift) dependency is
Apache-2.0, Copyright the Content Authenticity Initiative contributors.
The C2PA sample photo bundled for tests and the debug demo is the Content
Authenticity Initiative's public sample image.

---

# Nofilter (español)

Nofilter es una app de iPhone que te dice lo que una foto cuenta sobre su
propio origen — y nada más. Lee la evidencia que viaja *dentro* del archivo y
la informa con honestidad, en palabras llanas.

**Qué hace:** lee las credenciales de contenido C2PA (origen firmado, con
veredicto citable tipo *“Hecha con …”*); muestra pistas de metadatos de
herramientas de edición; analiza la textura y los patrones de compresión
(estadística calibrada, primera versión); y ofrece una segunda opinión
externa opcional con **tu propia clave** de OpenAI, Claude, Gemini, Grok,
Mistral, OpenRouter u otro servicio compatible con el formato de chat de
OpenAI, con consentimiento en cada escaneo y contacto únicamente con el
proveedor que elijas. Las fotos pueden venir de la cámara, la fototeca o la
app Archivos. Galería con historial e
informes compartibles, en español e inglés.

**Qué no promete:** ninguna detección es infalible; “no se han encontrado
señales de IA” **nunca** significa “no es IA”; y la confianza se expresa con
palabras, no con porcentajes.

**Privacidad:** todo funciona dentro del teléfono, sin cuentas, sin analítica
y sin conexiones. La única excepción es la segunda opinión externa, opcional y
con consentimiento por escaneo.

**Compilar e instalar gratis:** Xcode 15+, abrir `Nofilter.xcodeproj`, elegir
tu equipo personal en *Signing & Capabilities* y pulsar Run con el iPhone
conectado. Con un Apple ID gratuito hay que repetir Run cada ~7 días.

Nofilter no está afiliada a Apple, Google, OpenAI ni a ningún otro proveedor. Licencia
[MIT](LICENSE).
