<img src="Lumi/Assets.xcassets/Marca.imageset/Marca.png" width="72" alt="Lumi Community icon">

# Lumi Community

Design a clock or calendar, save a personal layout and use it on the iPhone Home Screen. Lumi also includes a separate panel editor with six configurable shortcuts. The interface is in Brazilian Portuguese.

**Experimental · Based on Lumi 0.9 · SwiftUI and WidgetKit · iOS 17+ · [MIT](LICENSE)**

## Try a layout

1. Open **Perfil** and choose **Importar criação do Safari**. Select [Exemplo-Dark.json](Lumi/Exemplo-Dark.json) from Files.
2. Change the text or accent color and save the widget.
3. Add a Lumi widget to the Home Screen. Edit the widget to select your saved design.
4. For a shortcut panel, go to **Widgets → Painéis XL**. Assign an app or website to a shortcut and test the destination on your phone.

### Sample theme artwork

<img width="112" src="Lumi/Fundos/arte0.jpg" alt="Sand"> <img width="112" src="Lumi/Fundos/arte1.jpg" alt="Rose"> <img width="112" src="Lumi/Fundos/arte2.jpg" alt="Violet"> <img width="112" src="Lumi/Fundos/arte3.jpg" alt="Sunset"> <img width="112" src="Lumi/Fundos/arte4.jpg" alt="Ocean">

These are the sample backgrounds bundled with this edition. The community build uses its own artwork, app identifier, shared storage group and URL scheme.

## Build locally

Use a Mac with Xcode and the iOS 18 SDK or newer. Open [Lumi.xcodeproj](Lumi/Lumi.xcodeproj), select Lumi and choose an iPhone simulator. To check compilation from the repository root, run `sh Lumi/verificar.sh`.

For a device build, set a unique LUMI_ID in [Identidade.xcconfig](Lumi/Identidade.xcconfig). Select the same development team for the app and extension. Register the matching App Group and enable it on both targets. Keep signing credentials outside the repository.

The manual **Lumi iPhone** workflow builds from source. Choose an available runner. The script enables LUMI_XL with SDK 27 or later and uses the large layout with earlier SDKs. The test IPA needs signing for installation. Its Actions artifact is retained for one day and can be downloaded by people with read access. Never include private data in the build.

## How the project fits together

| File | What to explore |
| --- | --- |
| [App.swift](Lumi/App.swift) | Browse designs and import a JSON preset |
| [Modelo.swift](Lumi/Modelo.swift) | Share settings between the app and extension |
| [EditorPainel.swift](Lumi/EditorPainel.swift) | Customize shortcuts, photos and stickers |
| [Painel.swift](Lumi/Painel.swift) | Render panels and route shortcut taps |
| [Widget.swift](Lumi/Widget.swift) | Configure widgets and timeline updates |

Battery, brightness and connection values reflect the last app refresh. Step counts require optional motion access. Music shortcuts open an app. They do not control playback.

## Roadmap

- [ ] Verify saved layouts on a physical iPhone and document the tested OS and SDK.
- [ ] Add screenshots of the community build in Portuguese and English documentation.
- [ ] Test JSON import with missing fields and older presets.
- [ ] Review VoiceOver labels, contrast and larger text in the panel editor.

See [Contributing](CONTRIBUTING.md) for a first change or a bug report.
