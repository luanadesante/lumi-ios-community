# Contributing to Lumi

Issues and pull requests are welcome in Portuguese or English.

## Report a problem

Include the iOS version, device or simulator, widget size, steps to reproduce, expected result and actual result. Remove names, private photos, notifications, signing details and health data from attachments.

## Make a change

1. Fork the repository and create a branch for one change.
2. Follow the build instructions in [README.md](README.md). Keep personal identifiers and signing changes local.
3. Run `sh Lumi/verificar.sh` on macOS. State which tests you ran and which you could not run.
4. Describe the behavior before and after your change. For layout changes, include a cropped screenshot with sample data. Submit only code and artwork you may share under the MIT license.

## Manual checks

- Import Exemplo-Dark.json, edit the title, save, close the app and reopen it.
- Add a widget and check that the saved layout appears after selecting it.
- Duplicate a panel, edit one shortcut and confirm the original remains unchanged.
- Deny motion access and confirm the panel still opens.
- Try a web shortcut and a missing app. Record which destination opens.

For a first contribution, try improving a VoiceOver label or documenting a tested device configuration.
