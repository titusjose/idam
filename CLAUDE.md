# Idam: notes for Claude

A Windows 11 app in Blood (0.0.26), Win32 and GDI, that shows what uses a drive and clears what is safe to clear.
README.md is for users, CHANGELOG.md lists versions. This file has what you need to change the code.

## Limits to keep

- Small and quick is the point of the app. Measure before and after (`tools/measure.js`, `memory` in `tools/shot.ps1`) and say so if something gets worse.
  At 0.5.0: exe 631 KB (599 before the Overview); 12 to 13 MB when opened; start about 0.1 s; no processor time when idle.
  Highest while scanning a Windows drive with 320,000 folders: 33 to 36 MB, measured at 0.4.0 and not again since.
- No runtime, no libraries besides those of Windows. GDI was measured against Direct2D (README): stay with it unless you measure something better.
- The app never runs as administrator. Only one step at a time may ask for it.

## Layout

| Folder | What |
|---|---|
| `core/` | Everything that does not know Windows: `tally` (sums of a scan), `advice` (the rules: what can be cleared), `parts` (the drive split into pieces and parts, the ring's slices), `plan` (what a check found), `look` (colours, shapes, words), `window` (all views, mouse, keys), `about`, `tests` |
| `walk/` | Reads folders, with 8 tasks. Cannot write |
| `tidy/` | The only code that removes anything: check, clear, the administrator part |
| `win/` | The window: messages, one worker task, `draw` (GDI) |
| `cli/` | `scan.exe`, for the tests: prints a scan as JSON; `--check` and `--clear` only work in a practice folder |
| `tools/` | Setup, build, tests, pictures, pages |
| `docs/` | Home page, user guide, FAQ; plain HTML, nothing from other sites, in TITUSLabs' colours and fonts. Header and footer are the same in all three: change all three |
| `.github/` | What GitHub does: build and test, release, pages |
| `spikes/d2d/` | The Direct2D drawing that was compared; not built |

Events go into `core.App` (`moved`, `down`, `up`, `wheel`, `key`), which answers with an `Answer` (what the window must do) and a `Scene` (what to draw).
So nearly all behaviour can be tested without a window, in `core/tests.blood`.

## Set up and build

Git Bash, from the project's folder. Needs Blood 0.0.26 and Clang 16 or later. Paths of one computer go in `tools/local.sh` (ignored by git; see `tools/local.example.sh`).
If that file exists, respect where it sends output and temporary files.

    . tools/env.sh
    blood check --all-errors
    blood test
    bash tools/build.sh          # idam.exe in $OUT, scan.exe in $DEV

## Tests

Run from the same shell, so that `$OUT`, `$DEV` and `$TEMP` reach them: `powershell -NoProfile -ExecutionPolicy Bypass -File tools/NAME.ps1`

| Test | When | What |
|---|---|---|
| `blood test` | always | sums, rules, every view at many sizes and scales, the dialog |
| `test-clear.ps1` | after any change in `tidy/`, `walk/` or `core/advice.blood` | presses every button in made-up drives full of traps; compares every file |
| `test-folder.ps1` | after a change in `walk/` | links, hard links, locked, compressed and long paths; an independent count |
| `test-window.ps1` | after a change in `win/` or `core/window.blood` | the real window: clears, stops midway, scales of 100 to 250 % |
| `test-leak.ps1` | after a change in `walk/`, `win/` or `core/tally.blood` | memory over many rounds |
| `test-about.ps1` | after a change of name, version, license or address | all places agree |
| `test-portable.ps1` | after a change of the download, or of anything the app stores | packs the zip, unzips and runs it elsewhere, looks for files, settings and registry entries left behind |
| `test-open.ps1` | after a change in `launch` | opens Explorer and Settings, and closes them |

`tools/shot.ps1` drives the real window and saves pictures; its head lists the steps. Look at the pictures, light and dark.

Options for tests: `--practice FOLDER`, `--no-open` (opens nothing outside the app), `--dpi N` (draws as on a screen of that scale), `--free GB` (shows that much free space in a made-up drive, for pictures).
`click:X,Y` in `shot.ps1` counts from below the title bar, while the pictures include it (30 points).

GitHub runs all but `test-leak` (its figures need a person) and `test-open` (opens Explorer and Settings); `test-window` only warns there.
GitHub's machine has no `unzip`, starts with a 1024 x 768 screen and its disk ignores `compact /exe`. It runs everything as administrator, so what depends on *not* being one is only tested on a normal computer.

## Pages, logo, addresses

- `tools/icon.js` draws `win/app.ico` and the logo in `docs/img` from the rows in `core/about.blood`. Look at the small sizes after a change.
- `tools/pictures.ps1` takes all pictures in `docs/img`, of a made-up drive, and keeps the old one if a new one looks wrong.
- `tools/site.js` makes the published copy, fills in version and size, and checks the links.
- `tools/address.js` sets the repository's and the home page's address everywhere. `example.com` is a placeholder.
- Texts say "nano" and "no bloat", with measured figures. No claim against other apps ("smallest"), and nothing that was not checked in the code.
- "Portable" is a promise: the app saves no settings and writes nothing to the registry. Change the texts if that ever changes.
- The pages link to the zip of the version in `core/about.blood`, so push a new version to `main` together with its tag, or the download leads nowhere.
- Pages and releases are published by GitHub only: from `main`, and from a tag.

## Rules for clearing

They protect people's files. Do not loosen them, and add a trap to `make-practice.ps1` and a check to `test-clear.ps1` for every new rule.

- **Scripts that press things in a loop start the app with `--no-open`.** Without it one step out of time once opened 255 Explorer windows and used up all memory.
- **Test only in made-up drives**: `--practice FOLDER`, where FOLDER has a file named `.practice`. Never press a clearing button on a real drive, switch hibernation, empty the real Recycle Bin or answer Windows' administrator question. A person does those by hand (README, "To check by hand").
- Only names that a rule in `core/advice.blood` lists, only in its places, only what was there at the check (`cutoff`).
- `erase` opens a file, asks Windows where that handle really is, and deletes by the same handle. Never delete by path.
- Links are never followed. A link is removed as a link, or stays.
- Personal folders (`core.personal`) and git projects (`in_project`) stay, whatever a rule says.
- No button for Downloads, documents, projects, Docker and WSL disks, or anything else that only its owner can judge. Such a step has `why` and `how` instead of a button.
- `--admin` takes numbers of fixed places, never a path.
- A program that owns a folder must be closed first.

## The ring

- `Report.pieces` cuts the drive into pieces: steps, folders, and space without a folder. Each byte is in one, and they always add up to the drive's size. A part is the sum of its pieces.
- A second ring with the folders outside would draw the pieces themselves: they are in the order of the slices, and a folder's piece has its number in the tree.
- A step's part follows its `care`; `Careful` counts under Windows and programs. A new place of Windows or of programs goes in `of_system`.
- Colours of the parts are in `Theme`; never show one without its name.

## Blood: what cost time

- `rejected view_escapes`: a `for` element is borrowed; keep `s.clone()`.
- `rejected moved_read_param`: parameters are borrowed; take `move x: T` or clone.
- `rejected unbound_name: core.X` with many followers: one error in `core` hides the names from the other packages. Fix the first error in `core`.
- `rejected syntax_error: trailing brace closure`: in a condition write `if f({ x => ... })` or put it in parentheses.
- `$` in a string starts a value; write `$$` for the sign itself (`$$Recycle.Bin`).
- Failing calls such as `Vec.remove` need `try` or `catch`.
- `Vec.clear` keeps the room. For something that was once very large, assign `[]` (see `Found.reset`).
- A function of Windows has to be named in the `ffi.symbols` of its package as well as in the `extern service`.
- Name and version cannot be shared with `package.blood`: change both places (below).
- "native link failed", errno 13: a virus scanner still holds the exe that was just built or run. Build under another name, or wait.
- `--opt s` gives an exe a quarter smaller at the same speed. Always release with it (`tools/build.sh` does).
- Each `sort_by` adds about 3.5 KB to the exe. For a short list, insert in order (`put_in`).
- Words whose boxes overlap in one line are drawn twice where they do, and look bold.
- `blood lint` gives advice only; the "empty catch" warnings are meant that way.

## Release

1. Change the version in `core/about.blood` and `win/package.blood`; add it to CHANGELOG.md. The name is in the same two files (`NAME`; `product` and `description`).
2. `blood check`, `blood test`, `bash tools/build.sh`, then all tests above. Fix what fails.
3. Measure size, memory and start; update the README. `node tools/site.js EXE --here` puts version, sizes and the download into the pages (run `tools/pack.ps1` first). Take new pictures with `tools/pictures.ps1`, **only of a practice folder**: pictures of a real drive show people's folder names.
4. Look for private things in what you add: names in paths, folder names, addresses, keys.
5. Commit, tag `vX.Y.Z`. Push or publish only when the owner says so: a pushed tag makes a public release.
