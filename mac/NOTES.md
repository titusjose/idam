# Idam for the Mac: a trial

On the branch `macos` only, apart from the Windows app. Scans the disk, shows the ring, shows folders, parts and how the sum is made up, and moves ticked files to the Trash after a question. Clear Space names the best three to start with and gives advice, but deletes nothing. Other disks can be chosen. Published as a trial only, as a pre-release.

| File | What |
|---|---|
| `scan.blood` | Reads folders with `getattrlistbulk`: names and sizes of many files in one call. Cannot write |
| `page.blood` | Whose a folder is, the five parts, which files may be listed for the Trash |
| `rows.blood` | The lines of the views besides the biggest files. They always add up: a folder's to the folder, a part's to the part |
| `advice.blood` | What can be cleared: places, how safe, what to do. Advice only. A rule also decides the part that its folders count in, so all safe advice together is "Safe to clear" |
| `calls.blood` | The functions for the shell; Blood makes `idam.h` from them |
| `shell.m` | The window, all AppKit: sidebar with logo and ring, table, sheet. `move` is the only place that changes files |
| `drive.m` | Test: the app's source with a hand that presses the buttons. Not in the app |
| `build.sh`, `test.sh`, `make.sh` | Build and test on a Mac; `make.sh` makes the made-up disk |
| `commands.sh` | Asks the tools on GitHub's Mac whether they know the commands that the advice names |
| `pack.sh`, `try.txt` | The zip for people who try the app, unpacked and started once before it is kept |
| `tests.blood` | Runs on Windows too, with `blood test` |

`core/` is used as it is. Outside this folder only `workspace.blood` (one more member) and `.github/workflows/macos.yml` belong to the trial.

## How it works
- `/` is macOS' sealed part, so the scan begins at `/System/Volumes/Data`, where everybody's files are. Paths are shown, and files moved, as `/Users/...`.
- Another disk that begins inside is not entered, links are not followed, a file with several names counts once.
- Folders that are only in iCloud are not downloaded for a scan (`setiopolicy_np`).
- What is used but was not found (sealed system, swap, snapshots, closed folders) counts under "macOS and apps". Copies made by the Finder share their space; they count once each, and never beyond what is used.
- Listed for the Trash: one's own files and Downloads. Not: the Library, hidden folders, files inside packages (Photos library, .app, .key).
- Free space is what `df` says. The Finder shows more, as it adds what macOS could free by itself.
- Another disk (`/Volumes/NAME`): what is on it counts as one's own, but for folders with names of macOS, hidden ones and backups of Time Machine, which are never listed for the Trash. Its Trash is `.Trashes` at its top. Used is what this disk uses by itself, as disks in one container share their free space. Disks in the network and those that cannot be changed are not offered.
- Choosing a disk lets go of what was shown; only one scan is kept, for the memory's sake.
- The best three are picked as on Windows (`core.best`), with no more than one more view: a heading in Clear Space.
- One table serves all views (`view` in `shell.m`); `idam_show` makes the lines, and they stay until the next call. Double click or Cmd+Down opens, Cmd+Up goes up, as in the Finder; Cmd+1 to 9 are the views and parts.
- A file that went to the Trash moves in the tree too, so the sums hold without a new scan.
- Sizes count as in the Finder: 1 GB is 1,000,000,000 bytes.

## Building from Windows
Blood 0.0.26 compiles for `macos-arm64` on Windows, but stops at Apple's `libtool`; linking and AppKit need a Mac. So GitHub's Mac builds and tests, and Windows checks the Blood part.

## Trying it on a Mac
Each run that passes keeps `Idam-mac-trial.zip` for 90 days: on GitHub under Actions, Mac trial, the newest run with a green tick, at the bottom under Artifacts. GitHub asks for a sign-in there. `try.txt`, in the zip, says how to open the app.

A tag `mac-trial-N` on this branch makes a pre-release of it (text: `release.md`), once all tests pass; each push goes through the same steps without that one. Ask the owner before each tag. The page about it is `docs/mac.html` on `main`; its download link names the tag.

## Advice: what no document confirms
The places and commands in `advice.blood` were compared with each program's documentation or source on 2027-01-02. Not found there:
- Apple: that DerivedData and DeviceSupport are made again (developers say so, Apple's pages do not); that logs may be deleted by hand.
- The folders in Library/Caches of Safari, Edge, Brave and Arc, and Yarn 1's. They are caches by their place.
- How to delete a model in LM Studio, and its older folder `.cache/lm-studio`. Both stay "Check first".

## When a run fails without a log
"The job was not acquired by Runner" means that GitHub had no Mac free for 15 minutes; nothing was built or tested. Start it again on GitHub with Re-run jobs, or with the next push. While a run only waits, it says "in progress" too: look at its steps before taking it for a test that hangs.

## Limits known
- One reader. Windows' Idam has 8; measure before adding any.
- Paths over 1,024 bytes are not opened; such folders count as closed.
- Signed without a name: another Mac will refuse a downloaded copy until its owner allows it. A real release needs Apple's paid membership.
- Without Full Disk Access macOS closes some folders, and asks about Desktop, Documents and Downloads at the first scan. GitHub's Mac cannot show those questions.
