HYBRID ELITE MAFIA - HEM PLUG-INS FOR MAC (free)

WHAT YOU GET
  Every HEM plug-in as VST3 and as Audio Unit (AU).
  Apple-silicon and Intel Macs, macOS 11 or newer.

INSTALL
  1. Double-click the .pkg file.
  2. If macOS says it "cannot be opened because it is from an unidentified developer"
     (or "Apple could not verify..."):
       - Open System Settings > Privacy & Security.
       - Scroll down. Next to the message about the HEM installer, click "Open Anyway".
       - Type your Mac password if asked, then click Open.
     (On older macOS you can instead right-click the .pkg and choose Open.)
     This happens because the installer is not signed with a paid Apple developer ID.
  3. Click through the installer. It asks for your Mac password to write into
     /Library/Audio/Plug-Ins.
  4. Restart your music app. In Logic Pro the plug-ins are under Audio Units > HEMm.

WHERE THE FILES GO
  /Library/Audio/Plug-Ins/VST3/        HEM Suite, HEM WAVE, The Hybrid Core,
                                       HEM Dark Matter, HEM-Elite-Rack (.vst3)
  /Library/Audio/Plug-Ins/Components/  one .component per plug-in

  The Audio Units load the VST3 files, so do not delete the VST3 folder items.

PLEASE TELL US HOW THEY LOOK AND WORK
  These are the first Mac versions. They passed Apple's and Steinberg's automatic
  checks, but we have not seen them inside a music app on a real Mac yet.
  If you try them, please let us know - good or bad:
    https://github.com/The-Hybrid-Elite-Mafia/HybridCore/issues/new
  Helpful to include:
    - your Mac (Apple-silicon M1/M2/M3/M4 or Intel) and macOS version
    - your music app (Logic, Ableton, FL Studio, ...) and VST3 or Audio Unit
    - which plug-in, and a screenshot of its window if you can
    - anything that looks wrong: blurry or cut-off faceplate, knobs that don't
      move, no sound, crashes, or the plug-in not showing up
  Thank you - Hybrid Elite Mafia

UNINSTALL
  Delete the HEM .vst3 files and the HEM .component files from the two folders above.

LICENCES
  HEM plug-ins: GNU GPL version 3 (see LICENSE-HEM-GPLv3.txt).
  Built with the Steinberg VST3 SDK (MIT licence, LICENSE-VST3-SDK.txt) and
  Apple's AudioUnitSDK (Apache 2.0, LICENSE-AudioUnitSDK.txt).
  VST is a registered trademark of Steinberg Media Technologies GmbH.
