# MacAwake and WinAwake releases

MacAwake (macOS 14 or later, Apple silicon and Intel) and WinAwake (Windows 11, x64) keep the
screen awake during long unattended runs: when you have not touched the computer for a few
minutes, the app moves the cursor by one pixel and back.

This repository holds ready-made builds only. The source code is private.

## Install and update

Use the command the maintainer sent you. Updating is the same command again.
Do not download the zip in a browser and do not run commands from a release page.

MacAwake shows a line "Update available" in its panel when a newer release exists. The button
opens the release page; to update, run the same command you installed with.

## First start on a Mac

1. Click the red arrow in the menu bar and press Start.
2. Open System Settings, Privacy & Security, Accessibility, and turn MacAwake on. If it is not in the
   list, press + and choose MacAwake in Applications.
3. The arrow turns green. After an update you do not need to do this again.

## What you are trusting

- You trust the maintainer and the maintainer's GitHub account. Apple has not reviewed these builds.
- The source code is closed: you cannot compare a build with it.
- MacAwake asks for the Accessibility permission, which lets an app control input.
- The Mac installer accepts a build only if it is signed with the MacAwake release key. The
  checksum file in a release only protects against a broken download.
- WinAwake is not signed. On Windows you trust this repository as a whole.

## If the icon turns orange after an update

Do not allow Accessibility again. Tell the maintainer. It means the build was signed with a
different key than the one you allowed before.

## What the apps send

MacAwake asks GitHub once a day for the number of the latest release. GitHub sees your IP
address, the time and the app version. Nothing else is sent. To switch the check off:

    defaults write io.anton.macawake updateCheckEnabled -bool false

WinAwake does not use the network.
