# Disk Space

A small Windows 11 app, written in Blood, that shows what uses a drive and how to clear space.
Looking changes nothing. Under Clear space, buttons remove what is safe to remove, each after a check and your yes.
The app itself runs without administrator rights; Windows asks only for a step that needs them.

Run `D:\Tools\blood-out\disk-space\disk-space.exe [DRIVE] [--light|--dark]`, for example `disk-space.exe D`.

- **Folders**: biggest first. Click to go in, Backspace to go back. The icon on a row opens it in Explorer.
- **Biggest files**
- **Clear space**: steps sorted by size, with what it is, whether it is safe, and a button or, where there is none, why and how to do it yourself. "Up to" means that only part may come free.
- **Not counted**: how the total is made up, and what could not be read.

Esc stops a scan, Tab changes the view, arrows and Enter work in the lists, Ctrl+Enter presses a step's button.

## Clearing

A button first checks: what is there now, its real size, and which program uses it. It then lists what goes and what
stays and why, asks, does it, and shows the space that came free, measured on the drive.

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

- Space taken on the disk, not file length: compressed and sparse files count what they really use.
- Links and junctions are not followed. A file with several names (hard links) counts once, in the folder where it is met first.
- "Folders that could not be read" is worked out: used space minus everything found.

## Measured on 2026-12-30 (8 threads, NVMe drives, files already in Windows' cache)

| | C | D |
|---|---|---|
| Files | 920,366 | 502,035 |
| Scan | 15 s (35.6 s the first time, with 4 readers) | 3.5 s |
| Used, as Windows shows it | 230.92 GB | 369.95 GB |
| Files and folders found | 201.65 GB | 365.64 GB |
| File table and space set aside | 6.62 GB | 0.57 GB |
| In folders that could not be read | 22.65 GB (143) | 3.74 GB (2) |
| Memory after the scan (highest) | 20 MB (44 MB) | 15 MB (17 MB) |

The exe is 583 KB (652 KB before it had buttons; `--opt s` makes the difference). Before a scan it uses 12 MB, of which 2 MB is its own, and it starts in about 0.08 s. It uses no processor time when idle. More in `results/`.

## GDI or Direct2D

The first version of the window, after scanning D, memory of its own only (`results/drawing.txt`):

| | exe | memory | start |
|---|---|---|---|
| **GDI (used)** | 629 KB | 5 MB | 0.09 s |
| Direct2D into a GDI surface, software | 623 KB | 9.5 MB | 0.77 s |
| Direct2D into a GDI surface, default | 623 KB | 11.8 MB | 0.76 s |
| Direct2D straight to the window | 623 KB | 71 MB | 0.74 s |

The last one was measured with a window whose picture could not be captured, so take it as a rough figure.

## Limits

- With "Transparency effects" off in Windows, Mica shows as a plain colour.
- Screen readers cannot read the window's contents.
- Extra data streams inside files are not counted.
- Advice goes by folder and file names, so a folder with a well-known name can be taken for a cache. The check shows the full path before anything goes.
- Tried on made-up folders only: Windows' administrator question, switching hibernation, and emptying the real Recycle Bin have not been run.

## Build and test

In Git Bash, from this folder:

    . tools/env.sh                             # keeps Blood's caches on D
    blood build win --release --opt s -o "$OUT\\disk-space.exe"
    blood build cli --release --opt s -o "$DEV\\scan.exe"   # the scanner alone, prints JSON; for the tests
    blood test

`D:\Tools\blood-out\disk-space` holds only the app. `D:\Tools\blood-out\disk-space-dev` holds the rest: `scan.exe`,
`disk-space-d2d-0.exe` and `-1.exe` (the first version drawn with Direct2D, on the graphics card and in software),
and `disk-space-old.exe` and `scan-old.exe` (as they were before the buttons).

- `tools/make-practice.ps1`: makes a small made-up drive full of traps. `disk-space.exe --practice FOLDER` works in it and nowhere else.
- `tools/test-clear.ps1`: presses every button in made-up drives and compares every file before and after.
- `tools/test-folder.ps1`: makes a folder with links, hard links, a locked folder and odd files, checks the scan, removes it.
- `tools/check-size.ps1 FOLDER`: a separate count to compare with.
- `tools/test-open.ps1`: presses the buttons that open Explorer and Settings.
- `tools/shot.ps1`: drives the real window and takes pictures.
