# Releases and updates

The Android, Windows and Linux versions look at this repository's
[latest release](https://github.com/rudrahnpatel/tickerton/releases/latest) when they start, at most
every six hours, and from **Settings, Updates, Check**. A newer version is offered as
**Update**, **Later** or **Skip this version**. The download carries on in the background.

- **Android** shows its own install screen at the end. An app cannot skip that. The first time, it also
  asks you to allow installs from Tickerton.
- **Windows and Linux** replace the program file and start again. Choose *When I close the game* to
  have it done then instead. A `google.cfg` beside the program stays.
- **Web** needs nothing. A reload is the update.

Each download is checked against the size and SHA-256 that GitHub publishes for it. Drafts and
pre-releases are ignored.

## Publishing one

```
tools/release.sh 1.2.0 notes.md
```

It writes the version into the project, builds all four, checks the APK's key and version, commits,
pushes, and creates the release `v1.2.0`. With `DRY=1` in front it stops before the commit. The game
shows your notes to players up to the first `---`, so keep them to a few short `- ` points.

Where `gh` may not create releases, such as in a Claude session, put `VIA=branch` in front instead. The
finished files then wait on the branch `release-files`, and **Actions, Publish release, Run workflow** on
GitHub publishes them and removes the branch. Nothing is published until somebody presses that button.

## The signing key

Android installs an update only if it is signed with the same key as the copy on the phone. The key is
not in this repository. `key.properties`, which git ignores, says where it is:

```
storeFile=/home/you/.android-keys/tickerton-release.jks
storePassword=...
keyAlias=tickerton
keyPassword=...
```

**Back up both files.** If the key is lost, everybody has to uninstall the game and start over with a
new one. The Android client in Google Cloud also has to match the key's SHA-1:
`91:C2:4B:95:39:62:8F:F7:13:96:CD:1B:54:4B:EF:91:B2:BD:B3:97`.
