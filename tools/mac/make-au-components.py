#!/usr/bin/env python3
"""Make one Audio Unit (.component) for every HEM plug-in class in a folder of built VST3 bundles.

Each component is a small bundle:
    <Name>.component/Contents/Info.plist        AudioComponents entry + which VST3 class it wraps
    <Name>.component/Contents/MacOS/HEMAU       the AU wrapper (au/auwrapper) with its own Cocoa view class
It loads the installed VST3 from /Library/Audio/Plug-Ins/VST3/<Bundle>.vst3 at run time.

usage: make-au-components.py --vst3 <folder with .vst3> --build <cmake build dir> --out <folder>
                             [--manufacturer HEMm] [--jobs N]
Prints one line per component and a summary; exits non-zero if any component failed to build.
"""
import argparse
import concurrent.futures as cf
import hashlib
import json
import os
import plistlib
import re
import subprocess
import sys
from pathlib import Path

ALNUM = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"


def load_moduleinfo(bundle: Path):
    """moduleinfo.json is JSON5-style (may carry trailing commas)."""
    p = bundle / "Contents" / "Resources" / "moduleinfo.json"
    if not p.is_file():
        raise RuntimeError(f"{bundle.name}: no Contents/Resources/moduleinfo.json")
    text = p.read_text(encoding="utf-8")
    text = re.sub(r",(\s*[}\]])", r"\1", text)
    return json.loads(text)


def four_cc(seed: str, taken: set) -> str:
    salt = 0
    while True:
        h = hashlib.sha1(f"{seed}#{salt}".encode()).digest()
        code = "".join(ALNUM[b % len(ALNUM)] for b in h[:4])
        if code not in taken and not code.islower():   # Apple reserves all-lowercase codes
            taken.add(code)
            return code
        salt += 1


def safe_file_name(name: str) -> str:
    return re.sub(r'[/:\\]', "-", name).strip() or "HEM Plug-in"


def version_int(text: str) -> int:
    parts = [int(x) for x in re.findall(r"\d+", text or "")][:3] + [0, 0, 0]
    return (parts[0] << 16) | (parts[1] << 8) | parts[2]


def build_one(job, args, includes, link):
    out_bundle = args.out / f"{job['file']}.component"
    macos = out_bundle / "Contents" / "MacOS"
    macos.mkdir(parents=True, exist_ok=True)
    obj = args.work / f"{job['view']}.o"
    arch = ["-arch", "arm64", "-arch", "x86_64", "-mmacosx-version-min=11.0"]
    inc = sum((["-I", i] for i in includes), [])
    compile_cmd = ["xcrun", "clang++", "-std=c++2b", "-O2", "-w", *arch, *inc,
                   f"-DSMTG_AUCocoaUIBase_CLASS_NAME={job['view']}", "-DSMTG_AUWRAPPER_USES_AUSDK",
                   "-DCA_USE_AUDIO_PLUGIN_ONLY=0", "-DRELEASE=1",
                   "-c", str(args.view_source), "-o", str(obj)]
    r = subprocess.run(compile_cmd, capture_output=True, text=True)
    if r.returncode:
        return job, False, "compile: " + r.stderr[-2000:]
    libs = list(link)
    link_cmd = ["xcrun", "clang++", "-bundle", *arch, str(obj),
                f"-Wl,-force_load,{libs[0]}", *libs[1:],
                "-framework", "AudioUnit", "-framework", "AudioToolbox", "-framework", "CoreMIDI",
                "-framework", "CoreFoundation", "-framework", "Cocoa", "-framework", "CoreAudio",
                "-o", str(macos / "HEMAU")]
    r = subprocess.run(link_cmd, capture_output=True, text=True)
    if r.returncode:
        return job, False, "link: " + r.stderr[-2000:]
    plist = {
        "CFBundleDevelopmentRegion": "English",
        "CFBundleExecutable": "HEMAU",
        "CFBundleIdentifier": f"com.hybridelitemafia.au.{job['id']}",
        "CFBundleInfoDictionaryVersion": "6.0",
        "CFBundleName": job["name"],
        "CFBundlePackageType": "BNDL",
        "CFBundleSignature": "????",
        "CFBundleShortVersionString": job["version"],
        "CFBundleVersion": job["version"],
        "LSMinimumSystemVersion": "11.0",
        "NSHumanReadableCopyright": "The Hybrid Elite Mafia. Free software (GPLv3).",
        "AudioComponents": [{
            "name": f"Hybrid Elite Mafia: {job['name']}",
            "description": job["name"],
            "factoryFunction": "AUWrapperFactory",
            "manufacturer": args.manufacturer,
            "subtype": job["subtype"],
            "type": job["type"],
            "version": version_int(job["version"]),
            "sandboxSafe": True,
            "tags": ["Synthesizer"] if job["type"] == "aumu" else ["Effects"],
        }],
        # The HEM plug-ins are stereo: effects 2 in / 2 out, instruments 0 in / 2 out.
        "AudioUnit SupportedNumChannels": [{"Inputs": "0", "Outputs": "2"}] if job["type"] == "aumu"
                                          else [{"Inputs": "2", "Outputs": "2"}],
        "VST3 Plug-in": job["vst3"],
        "HEM VST3 Class": job["name"],
        "HEM Cocoa View": job["view"],
    }
    with open(out_bundle / "Contents" / "Info.plist", "wb") as f:
        plistlib.dump(plist, f)
    (out_bundle / "Contents" / "PkgInfo").write_text("BNDL????")
    r = subprocess.run(["codesign", "--force", "-s", "-", str(out_bundle)], capture_output=True, text=True)
    if r.returncode:
        return job, False, "codesign: " + r.stderr[-1000:]
    return job, True, ""


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--vst3", type=Path, required=True)
    ap.add_argument("--build", type=Path, required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--manufacturer", default="HEMm")
    ap.add_argument("--jobs", type=int, default=os.cpu_count() or 2)
    ap.add_argument("--list", type=Path, help="write a TSV of type/subtype/manufacturer/name for auval")
    args = ap.parse_args()

    includes = [l.strip() for l in (args.build / "au_include.txt").read_text().splitlines() if l.strip()]
    link = [l.strip() for l in (args.build / "au_link.txt").read_text().splitlines() if l.strip()]
    args.view_source = Path(includes[0]) / "aucocoaview.mm"
    args.work = args.build / "au-components-work"
    args.work.mkdir(parents=True, exist_ok=True)
    args.out.mkdir(parents=True, exist_ok=True)

    jobs, taken, seen_names = [], set(), set()
    for bundle in sorted(args.vst3.glob("*.vst3")):
        info = load_moduleinfo(bundle)
        version = info.get("Version", "1.0.0")
        for c in info.get("Classes", []):
            if c.get("Category") != "Audio Module Class":
                continue
            name = c.get("Name", "").strip()
            if not name or name in seen_names:
                continue
            seen_names.add(name)
            subs = c.get("Sub Categories", []) or []
            is_inst = any("Instrument" in s for s in subs)
            digest = hashlib.sha1(f"{bundle.name}/{name}".encode()).hexdigest()
            jobs.append({
                "name": name,
                "file": safe_file_name(name),
                "id": re.sub(r"[^A-Za-z0-9]+", "-", name).strip("-").lower() or digest[:8],
                "vst3": bundle.name,
                "type": "aumu" if is_inst else "aufx",
                "subtype": four_cc(f"{bundle.name}/{name}", taken),
                "view": f"HEMAUView_{digest[:16]}",
                "version": c.get("Version") or version,
            })

    ok = failed = 0
    with cf.ThreadPoolExecutor(max_workers=args.jobs) as pool:
        for job, good, why in pool.map(lambda j: build_one(j, args, includes, link), jobs):
            if good:
                ok += 1
                print(f"OK    {job['type']} {job['subtype']} {args.manufacturer}  {job['name']}  ({job['vst3']})")
            else:
                failed += 1
                print(f"FAIL  {job['name']}: {why}")
    if args.list:
        with open(args.list, "w") as f:
            for j in jobs:
                f.write(f"{j['type']}\t{j['subtype']}\t{args.manufacturer}\t{j['name']}\n")
    print(f"\nAU components: {ok} built, {failed} failed, from {len(list(args.vst3.glob('*.vst3')))} VST3 bundle(s)")
    return 0 if failed == 0 and ok > 0 else 1


if __name__ == "__main__":
    sys.exit(main())
