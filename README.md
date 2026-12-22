# Nofilter

**¿Es IA o no? Lo que una foto cuenta sobre su propio origen.**

[Español](#español) · [English](#english)

---

## Español

Nofilter es una app de iPhone que busca en una foto pistas sobre su origen y
te las explica en palabras llanas, sin prometer más de lo que sabe.

### Qué hace

- **Lee el origen firmado (C2PA Content Credentials).** Si la foto lleva
  credenciales, muestra con qué se hizo: *«Hecha con …»*.
- **Busca pistas en los metadatos** que dejan algunas herramientas de edición.
- **Analiza la imagen en el teléfono:** textura, suavidad y patrones de
  compresión. Es estadística, no una red neuronal.
- **Pide una segunda opinión a una IA (opcional),** con tu propia clave.
- **Guarda un historial** en el dispositivo y permite compartir cada informe
  como imagen.
- **Funciona en español e inglés.**

### De dónde pueden venir las fotos

- La cámara
- La fototeca
- La app Archivos (iCloud Drive, Descargas…)

### Proveedores de IA compatibles

| Proveedor | Qué aporta |
|---|---|
| OpenAI | Verificación oficial de origen de OpenAI y opinión visual |
| Claude | Opinión visual |
| Gemini | Opinión visual |
| Grok | Opinión visual |
| Mistral | Opinión visual |
| OpenRouter | Opinión visual |
| Otra API | Opinión visual de cualquier servicio HTTPS compatible con el formato de chat de OpenAI |

Para usar uno, abre **Ajustes**, elige el proveedor y pega tu clave. También
puedes cambiar el modelo, siempre que acepte fotos. El proveedor puede cobrarte
por el uso de su API.

### Qué no promete

- **Ninguna detección es infalible.** Puede equivocarse en ambos sentidos.
- **«No se han encontrado señales de IA» no significa «no es IA».**
- **La opinión de una IA es una señal más,** no un veredicto.
- **La confianza se expresa con palabras,** no con porcentajes.

### Privacidad

- Sin cuentas, sin analítica y sin servidores propios.
- El análisis principal se hace dentro del teléfono.
- La foto solo sale de él si pides la segunda opinión, y la app te pide
  permiso cada vez.
- Antes de enviarla se eliminan la ubicación y los metadatos de edición.
- Las claves se guardan en el llavero de iOS (Keychain).

### Instalación

Necesitas un Mac con Xcode 16 o posterior y un iPhone con iOS 17 o posterior.

1. Clona el repositorio:

   ```bash
   git clone https://github.com/PNGG27/Nofilter.git
   ```

2. Abre `Nofilter.xcodeproj` en Xcode.
3. En *Signing & Capabilities*, elige tu equipo personal.
4. Conecta el iPhone, selecciónalo y pulsa **Run**.
5. Si iOS no confía en el desarrollador, ve a Ajustes → General → VPN y
   gestión de dispositivos, y confía en tu Apple ID.

Con un Apple ID gratuito, la app caduca a los 7 días más o menos. Pulsa **Run**
otra vez para renovarla.

### Código abierto

Nofilter es open source, con licencia [MIT](LICENSE). Puedes usarlo, estudiar
cómo funciona, modificarlo y compartirlo, siempre que conserves el aviso de
copyright y la licencia.

Queremos que sea abierto porque una app que opina sobre si una foto es real
debe poder revisarse: cualquiera puede comprobar cómo llega a sus conclusiones
y qué hace con tus fotos.

### Contribuir

Las aportaciones son bienvenidas. Abre un *issue* para contar un fallo o una
idea, o envía un *pull request*. Antes de enviarlo, pasa los tests en Xcode con
**Cmd+U**. No incluyas nunca claves de API.

### Autor

Creado y dirigido por [PNGG27](https://github.com/PNGG27), y desarrollado con
ayuda de AirBuild y Claude.

---

## English

Nofilter is an iPhone app that looks for clues about a photo's origin and
explains them in plain words, without promising more than it knows.

### What it does

- **Reads signed provenance (C2PA Content Credentials).** If the photo carries
  credentials, it shows what made it: *“Made with …”*.
- **Looks for metadata hints** left by some editing tools.
- **Analyzes the image on your phone:** texture, smoothness and compression
  patterns. This is statistics, not a neural network.
- **Asks an AI for a second opinion (optional),** with your own key.
- **Keeps a history** on the device and lets you share each report as an image.
- **Works in Spanish and English.**

### Where photos can come from

- The camera
- Your photo library
- The Files app (iCloud Drive, Downloads…)

### Supported AI providers

| Provider | What it adds |
|---|---|
| OpenAI | OpenAI's official provenance check and a visual opinion |
| Claude | Visual opinion |
| Gemini | Visual opinion |
| Grok | Visual opinion |
| Mistral | Visual opinion |
| OpenRouter | Visual opinion |
| Other API | Visual opinion from any HTTPS service compatible with the OpenAI chat format |

To use one, open **Settings**, choose the provider and paste your key. You can
also change the model, as long as it accepts photos. The provider may charge
you for using its API.

### What it does not promise

- **No detection is infallible.** It can be wrong in either direction.
- **“No AI signals found” does not mean “this is not AI”.**
- **An AI's opinion is one more signal,** not a verdict.
- **Confidence is given in words,** not percentages.

### Privacy

- No accounts, no analytics and no servers of our own.
- The main analysis happens on your phone.
- The photo only leaves it if you ask for the second opinion, and the app asks
  for your permission every time.
- Location and editing metadata are removed before it is sent.
- Keys are stored in the iOS Keychain.

### Installation

You need a Mac with Xcode 16 or later and an iPhone with iOS 17 or later.

1. Clone the repository:

   ```bash
   git clone https://github.com/PNGG27/Nofilter.git
   ```

2. Open `Nofilter.xcodeproj` in Xcode.
3. In *Signing & Capabilities*, choose your personal team.
4. Connect your iPhone, select it and press **Run**.
5. If iOS does not trust the developer, go to Settings → General → VPN &
   Device Management and trust your Apple ID.

With a free Apple ID, the app expires after about 7 days. Press **Run** again
to renew it.

### Open source

Nofilter is open source under the [MIT](LICENSE) license. You can use it, study
how it works, modify it and share it, as long as you keep the copyright and
license notice.

We want it to be open because an app that gives an opinion on whether a photo
is real should be open to review: anyone can check how it reaches its
conclusions and what it does with your photos.

### Contributing

Contributions are welcome. Open an issue to report a bug or share an idea, or
send a pull request. Before sending it, run the tests in Xcode with **Cmd+U**.
Never include API keys.

### Author

Created and directed by [PNGG27](https://github.com/PNGG27), and developed with
help from AirBuild and Claude.

---

## Licencia y avisos · License and notices

[MIT](LICENSE) — Copyright (c) 2026 PNGG27.

- [c2pa-swift](https://github.com/contentauth/c2pa-swift) is licensed under
  Apache-2.0, Copyright the Content Authenticity Initiative contributors.
- The bundled C2PA sample photo is the Content Authenticity Initiative's public
  sample image.
- Nofilter is an independent project. It is not affiliated with or endorsed by
  Apple, Google, OpenAI or any other provider mentioned here. SynthID is a
  Google technology.
