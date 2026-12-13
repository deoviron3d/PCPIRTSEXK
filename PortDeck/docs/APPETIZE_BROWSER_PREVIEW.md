# Browser preview with Appetize

The iPhone `.ipa` and the browser-preview build are different outputs.

- `PortDeck-unsigned-ipa` is an iOS device build. It is unsigned and cannot be installed normally until signed.
- `PortDeck-Appetize-Simulator` contains a Debug iOS Simulator `.app` bundle packaged as a ZIP. This is the build to upload to a browser-based iOS simulator such as Appetize.

## Steps

1. Run the GitHub Actions workflow successfully.
2. Download the `PortDeck-Appetize-Simulator` artifact and extract it if the Appetize upload page asks for the app bundle rather than the ZIP.
3. Upload the simulator `.app` bundle to Appetize and launch the preview in Safari.

A browser simulator is not the same as a physical iPhone. Hardware-dependent behavior, controllers, Metal performance, file access, and runtime integrations may differ. This project still needs real-device testing for those features.
