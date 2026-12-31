# Changelog

The version here, in `core/about.blood` (About) and in `win/package.blood` (the exe's file properties) is the same;
`tools/test-about.ps1` checks the last two.

## 0.5.0 - 2026-12-31

- Overview, the first view after a scan: a ring that splits the whole drive into safe to clear, check first, your files,
  Windows and programs, and free, with the name and size of each. In its middle: how much is safe to clear.
- Below the ring, "Start here": the best three things to clear. Pressing one shows it in Clear space.
- Pressing a slice, or its line beside the ring, shows only what is in that part. Pressing a line goes to that folder or step.
- The Overview says where a size is only "up to", how many folders could not be read, and where that space is counted.
- Keyboard: Tab goes through the Overview too, the arrow keys through its lines, and Esc or Backspace leaves a part.
- Colours of their own for the parts, and solid Safe and Check first labels with black text, in light and dark. Buttons,
  tabs and bars keep Windows' accent colour.
- A single file with a step of its own, such as a virtual disk in Downloads, no longer counts in the folder's step as well.
- Fixed: Scan again now also asks Windows for the free space, which stayed as it was when the app was opened.
- 613 KB instead of 599 KB, for the Overview. Memory, scan time and start are about as before.
- The home page and the user guide show the Overview, with new pictures.
- GitHub's builds also make a release whose tag was missed, and unpack Blood without `unzip`.

## 0.4.0 - 2026-12-30

- A logo and an icon of its own: the Malayalam ഇ with an English i inside.
- About has a button to the home page.
- A home page, a user guide and an FAQ.
- The download is a portable zip: unzip it and open the exe.
- GitHub builds and tests every change, makes the releases and publishes the pages.

## 0.3.0 - 2026-12-30

- New name: Idam, Malayalam for "space". It was called Disk Space before.
- About: who made it, the version and the MIT License. The (i) at the top or F1 opens it.
- The exe's file properties show the maker and the copyright.
- Scanning a Windows drive takes about 8 MB less memory at its highest point.
- Fixed: with a large display scale the window opened larger than the screen.
- Fixed: without any drive, pressing a key ended the app.
- The tools take their paths from settings, so that the project builds on any computer.

## 0.2.0 - 2026-12-30

- Clear space has buttons where a step can be done safely: each checks first, lists what goes and what stays, asks, and
  shows the space that came free. The other steps say why there is no button.
- Administrator rights are asked for only by the step that needs them.
- A look closer to Windows 11: cards, icons, the accent colour, hover and pressed states, light and dark.
- Smaller: 583 KB instead of 652 KB.

## 0.1.0 - 2026-12-30

- First version: scans a drive, shows the biggest folders and files, explains what can be cleared and what is not counted.
