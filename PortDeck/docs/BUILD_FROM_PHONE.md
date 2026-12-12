# Build the IPA without a Mac

1. Create a GitHub repo and upload this folder (the GitHub website lets you upload files).
2. Open **Actions → Build unsigned IPA → Run workflow**. It runs on a macOS runner that
   already has Xcode and XcodeGen is installed by the workflow.
3. When it finishes, download the `PortDeck-unsigned-ipa` artifact.
4. Sign and install it with your own Apple developer account, or a signing service that lets
   you keep `increased-memory-limit` and `extended-virtual-addressing`.
5. If the run fails, open the failing step's log and send it to me. This code has not been
   compiled yet, so the first run may need small fixes.
