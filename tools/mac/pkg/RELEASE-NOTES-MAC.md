# HEM Plug-ins for Mac 1.0.0 (free)

Every HEM plug-in for Mac: HEM Suite (22), HEM WAVE, The Hybrid Core, HEM Dark Matter (13) and HEM-Elite-Rack (120), each as **VST3** and **Audio Unit**, 157 in all.

- Apple-silicon (M1 and newer) and Intel Macs, macOS 11 Big Sur or newer.
- VST3 for Ableton Live, FL Studio, Cubase, Reaper, Studio One, Bitwig. Audio Unit for Logic Pro, GarageBand, MainStage.

## Install (pick one)

### Easiest: the ZIP (no password)
1. Download **HEM-Plugins-Mac-1.0.0.zip** below and double-click it to unzip.
2. In the unzipped folder, double-click **MAC_INSTALL.command**.
3. If macOS says it's from an unidentified developer: click Done/OK, open **System Settings > Privacy & Security**, scroll down, click **Open Anyway** (only once), then double-click MAC_INSTALL.command again. It installs every plug-in into your own plug-in folders and ends with "DONE!".
4. Restart your DAW. In Logic the Audio Units are under **HEMm**.

### Or: the installer package
1. Download **HEM-Plugins-Mac-1.0.0.pkg** and double-click it.
2. Same "Open Anyway" step as above the first time, then click through and type your Mac password when asked (it installs for all users).
3. Restart your DAW.

Use one or the other, not both. Full details: **README-MAC.txt** (and READ_ME_FIRST_MAC.txt inside the ZIP).

## What was checked
On GitHub's macOS test machines: the .pkg installs cleanly and Apple's Audio Unit validator (`auval -strict`) passes all 157 after install; on a second, empty test Mac the ZIP is unzipped with macOS's own tool, MAC_INSTALL.command is run, and `auval -strict` again passes all 157 from the user folders; and Steinberg's VST3 validator passes every test. Every plug-in is built for both Apple-silicon and Intel.

Not checked yet: use inside a music app on a real Mac with a screen (faceplate drawing on Retina displays).

## Tried them? Please tell us
These are the first Mac versions and we haven't seen them in a music app on a real Mac yet. If you try them, please **[open a note here](https://github.com/The-Hybrid-Elite-Mafia/HybridCore/issues/new)**, good or bad, with:
- your Mac (Apple-silicon or Intel) and macOS version
- your music app, and VST3 or Audio Unit
- which plug-in, and a screenshot of its window if you can
- anything wrong: blurry or cut-off faceplate, knobs that don't move, no sound, crashes, or the plug-in not showing up

## Licences
HEM plug-ins: GNU GPL v3. Built with the Steinberg VST3 SDK (MIT) and Apple AudioUnitSDK (Apache 2.0); the licence texts are attached. VST is a registered trademark of Steinberg Media Technologies GmbH.
