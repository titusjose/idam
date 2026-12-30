# Disk Space

A small Windows 11 app, written in Blood, that shows what uses a drive and how to clear space.
It deletes, moves and changes nothing. It needs no administrator rights.

Run `D:\Tools\blood-out\disk-space\disk-space.exe [DRIVE] [--light|--dark]`, for example `disk-space.exe D`.

- **Folders**: biggest first. Click to go in, Backspace to go back. The icon on a row opens it in Explorer.
- **Biggest files**
- **Clear space**: steps sorted by size, with what it is, whether it is safe, and how to do it. "Up to" means that only part may come free.
- **Not counted**: how the total is made up, and what could not be read.

Esc stops a scan, Tab changes the view, arrows and Enter work in the lists.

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

The exe is 652 KB. Before a scan it uses 12 MB, of which 2 MB is its own. It uses no processor time when idle. More in `results/`.

## GDI or Direct2D

Same window, after scanning D, memory of its own only (`results/drawing.txt`):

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
- Advice goes by folder and file names, so a folder with a well-known name can be taken for a cache.

## Build and test

In Git Bash, from this folder:

    . tools/env.sh                             # keeps Blood's caches on D
    blood build win -o "$OUT\\disk-space.exe"
    blood build cli -o "$OUT\\scan.exe"        # the scanner alone, prints JSON
    blood test

- `tools/test-folder.ps1`: makes a folder with links, hard links, a locked folder and odd files, checks the scan, removes it.
- `tools/check-size.ps1 FOLDER`: a separate count to compare with.
- `tools/test-open.ps1`: presses the buttons that open Explorer and Settings.
- `tools/shot.ps1`: drives the real window and takes pictures.
