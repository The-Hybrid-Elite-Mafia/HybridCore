# HEM Plug-ins for Mac 1.0.0 (free)

Every HEM plug-in for Mac: HEM Suite (22), HEM WAVE, The Hybrid Core, HEM Dark Matter (13) and HEM-Elite-Rack (120), each as **VST3** and **Audio Unit**, 157 in all.

- Apple-silicon (M1 and newer) and Intel Macs, macOS 11 Big Sur or newer.
- VST3 for Ableton Live, FL Studio, Cubase, Reaper, Studio One, Bitwig. Audio Unit for Logic Pro, GarageBand, MainStage.

## Install
1. Download **HEM-Plugins-Mac-1.0.0.pkg** below and double-click it.
2. This installer is not signed by Apple yet, so macOS will block it the first time. Open **System Settings > Privacy & Security**, scroll down, click **Open Anyway** next to the HEM installer message, then click Open.
3. Click through the installer and type your Mac password when asked.
4. Restart your music app (or rescan plug-ins). In Logic the Audio Units are under **HEMm**.

Full steps, file locations and uninstall: **README-MAC.txt** below.

## What was checked
On GitHub's macOS test machines: the installer installs cleanly, Apple's Audio Unit validator (`auval -strict`) passes all 157 after install, and Steinberg's VST3 validator passes every test. Every plug-in is built for both Apple-silicon and Intel.

Not checked yet: use inside a music app on a real Mac with a screen (faceplate drawing on Retina displays).

## Tried them? Please tell us
These are the first Mac versions and we haven't seen them in a music app on a real Mac yet. If you try them, please **[open a note here](https://github.com/The-Hybrid-Elite-Mafia/HybridCore/issues/new)**, good or bad, with:
- your Mac (Apple-silicon or Intel) and macOS version
- your music app, and VST3 or Audio Unit
- which plug-in, and a screenshot of its window if you can
- anything wrong: blurry or cut-off faceplate, knobs that don't move, no sound, crashes, or the plug-in not showing up

## Licences
HEM plug-ins: GNU GPL v3. Built with the Steinberg VST3 SDK (MIT) and Apple AudioUnitSDK (Apache 2.0); the licence texts are attached. VST is a registered trademark of Steinberg Media Technologies GmbH.
