# Idam

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/img/idam-dark.svg"><img src="docs/img/idam-light.svg" width="260" alt="The Idam logo"></picture>

**The nano disk utility for Windows 11.** One tiny exe, no bloat. It shows what uses the space on a drive, and clears
what is safe to clear. About 610 KB.

**Portable**: download the zip, unzip it anywhere, open `idam.exe`. Nothing to install, and it leaves no settings behind.

[Home page](https://titusjose.github.io/idam/) | [User guide](docs/guide.html) | [FAQ](docs/faq.html) | [Download the portable zip](https://github.com/titusjose/idam/releases/latest)

> I clear disk space on my Windows laptop regularly, and I wanted to try the Blood language on a real app. So I built
> Idam: a nano utility that does this one job, with no bloat.

*Idam* (ഇടം) is [Malayalam](https://en.wikipedia.org/wiki/Malayalam) for space. The [FAQ](docs/faq.html) tells more about the name and the logo.

![The whole drive as a ring, split by what you can do about the space](docs/img/light-overview.png)

- **Overview**: the whole drive in five parts: safe to clear, check first, your files, Windows and programs, free. Below, the best three things to start with. Click a part to see only what is in it.
- **Folders**: biggest first. Click to go in, Backspace to go back. The icon on a row opens it in Explorer.
- **Biggest files**
- **Clear space**: steps sorted by size, with what it is, whether it is safe, and a button or, where there is none, why and how to do it yourself. "Up to" means that only part may come free.
- **Not counted**: how the total is made up, and what could not be read.

![What can be cleared](docs/img/dark-clear.png)

Looking changes nothing. The app runs without administrator rights; Windows asks only for a step that needs them.
It has no network code; the Home page button in About opens your browser.

    idam.exe [DRIVE] [--light|--dark]      for example: idam.exe D

Esc stops a scan, Tab changes the view, arrows and Enter work in the lists, Ctrl+Enter presses a step's button, F1 or the (i) at the top opens About.

## Clearing

A button first checks: what is there now, its real size, and which program uses it. It then lists what goes and what
stays and why, asks, does it, and shows the space that came free, measured on the drive.

![The question before anything goes](docs/img/light-confirm.png)

| Button | Goes | Stays |
|---|---|---|
| Temporary files | what nothing touched for 7 days | newer things, files held open |
| Browser, app and graphics caches | the caches | bookmarks, passwords, sign-ins; everything while the program is open |
| npm, pip, uv, Conda archives, Yarn, NuGet, Gradle, Rust, Go, Arduino, PlatformIO and ESP-IDF | downloads the tool fetches again | anything else in those folders |
| Test browsers | Playwright's browsers | one that is running, profiles |
| Crash dumps, Windows crash dump | dumps and reports | other files beside them |
| Recycle Bin | all of it, after listing it by original name | |
| Hibernation file | switched off by Windows' own powercfg; the same window switches it back on | |

Administrator rights are asked for only for Windows' own temporary files, dumps and error reports, NVIDIA's downloads and hibernation.

No button, on purpose: Downloads (only you know what you need); Docker, WSL and other virtual disks (they hold your
systems); Windows Update leftovers and the previous Windows (Windows' own clean-up does it safely); restore points and
the page file (the right Windows window opens instead); pnpm (projects share its files); Maven (may hold packages
that exist nowhere else); AI models (large, and chosen by you).

What protects your files (`tidy/`):

- Only the names a step lists can go, only in its places, and only what was there at the check.
- Each file is opened first, Windows is asked where it really is, and that very file is deleted. Links are never followed.
- Places in Documents, Desktop, Downloads and the like, or inside a project (a `.git` folder above), stay.
- The administrator part takes only numbers of fixed places in Windows, never a path.
- Except for the Recycle Bin's, what goes cannot be brought back; the window says so before you agree.

## How it counts

- The parts of the Overview add up to the drive's size: every byte is in one part. What belongs to Windows and programs goes by folder names and places (`core/parts.blood`).
- Space taken on the disk, not file length: compressed and sparse files count what they really use.
- Links and junctions are not followed. A file with several names (hard links) counts once, in the folder where it is met first.
- "Folders that could not be read" is worked out: used space minus everything found.

## Limits

- Windows 11, 64-bit. Windows 10 has not been tried.
- The exe is not signed, so Windows may warn before it starts it the first time.
- With "Transparency effects" off in Windows, Mica shows as a plain colour.
- Screen readers cannot read the window's contents.
- Extra data streams inside files are not counted.
- Advice goes by folder and file names, so a folder with a well-known name can be taken for a cache. The check shows the full path before anything goes.

## Build

You need Windows, [Git for Windows](https://gitforwindows.org) (for Git Bash), Blood 0.0.26 and Clang 16 or later with the
Windows SDK and Visual C++ libraries. With `blood` and `clang` on PATH, in Git Bash, from this folder:

    . tools/env.sh
    blood test
    bash tools/build.sh

This makes `build/app/idam.exe` and `build/dev/scan.exe` (the scanner alone, for the tests). `tools/pack.ps1` packs the portable zip. If the tools are elsewhere,
or output should go elsewhere, copy `tools/local.example.sh` to `tools/local.sh` and change it; git ignores that file.

## Test

All tests work in made-up folders inside the temporary folder and remove them again. From the same Git Bash:

    for t in clear folder window about portable; do powershell -NoProfile -ExecutionPolicy Bypass -File tools/test-$t.ps1; done

- `test-clear`: presses every button in made-up drives full of traps and compares every file before and after.
- `test-folder`: links, hard links, a locked folder and odd files; an independent count must agree.
- `test-window`: clears and stops midway in the real window, at several display scales.
- `test-about`: name, version, maker, license and addresses agree everywhere.
- `test-portable`: packs the download, unzips it elsewhere, runs it there, and looks for anything left behind.
- `test-leak`: repeats scans, or all views, in one run and shows whether memory grows.
- `test-open`: presses the buttons that open Explorer and Settings, and closes what it opened.

`idam.exe --practice FOLDER` treats a folder with a file named `.practice` in it as a drive; `tools/make-practice.ps1` makes one.
`tools/shot.ps1` drives the real window and takes pictures. Notes for changing the code are in [CLAUDE.md](CLAUDE.md).

### To check by hand

The tests never touch the real Windows, so these need a person:

- [ ] Temporary files: press Clear, agree, and say **No** to Windows' administrator question. The protected folders stay, and the window says so.
- [ ] The same, saying **Yes**: the lines with a shield go as well.
- [ ] Hibernation file: Switch off, then Switch back on. `powercfg /a` shows the change.
- [ ] Recycle Bin: delete a file you do not need, press Empty. Only the bin of that drive is emptied.
- [ ] About, Home page: opens the home page in your browser.
- [ ] Move the window to a screen with another scale: text and lines stay sharp.

## Measured

Two NVMe drives, 8 threads, files already in Windows' cache:

| | Windows drive | Data drive |
|---|---|---|
| Files | 920,000 | 500,000 |
| Scan | 15 s | 3.5 s |
| Memory after the scan (highest) | 24 MB (33 to 36 MB) | 15 MB (17 MB) |

Opened, it uses 12 MB, of which 2 MB is its own. It starts in about 0.1 s and uses no processor time when idle.

The highest point comes from folders that are known but not read yet: up to 40,000 at once, because Windows' own
WinSxS holds 24,000 folders side by side. Scanning that drive again and again in one run took up to 53 MB, because the
old result stays until the new one is there. More in `results/`.

The window is drawn with GDI. The first version, after scanning the data drive, memory of its own only (`results/drawing.txt`):

| | exe | memory | start |
|---|---|---|---|
| **GDI (used)** | 629 KB | 5 MB | 0.09 s |
| Direct2D into a GDI surface, software | 623 KB | 9.5 MB | 0.77 s |
| Direct2D into a GDI surface, default | 623 KB | 11.8 MB | 0.76 s |
| Direct2D straight to the window | 623 KB | 71 MB | 0.74 s |

The last one was measured with a window whose picture could not be captured, so take it as a rough figure.

## Pages and releases

`docs/` holds the home page, the user guide and the FAQ. GitHub Actions (`.github/workflows/`) do three things:

- every push: build the app and run the tests on made-up folders;
- a tag such as `v0.4.0`: also make a release with the portable zip (`idam-VERSION-portable-x64.zip`: the exe and the license), its SHA-256 and the changelog entry
  (if GitHub missed the tag, the next push to `main` does it);
- a push to `main`: take new pictures of the app and publish the pages.

For a new repository, once: `node tools/address.js OWNER/REPO`, build, commit, and choose **GitHub Actions** as the source
under Settings, Pages. Until the addresses are set, the release and the pages stop with an error.

## License

Copyright (c) 2026 TITUSLabs. MIT License: see [LICENSE](LICENSE). The fonts of the pages, Funnel Display and Funnel Sans,
are under the SIL Open Font License: see `docs/fonts/`.
