# Installation and updates

Newuser Folio targets Sailfish OS 5.2 on 64-bit ARM devices (`aarch64`).
Check your Sailfish OS version in **Settings → About product**.
Newuser Folio is the new name for OfficeFish. Starting with 0.2.22, the
`harbour-folio` RPM replaces `harbour-officefish` during an upgrade.
Close the app before updating. The upgrade uses the existing locations
for settings, recent files and recovery drafts.

## Harpoon

1. On the phone, open [Harpoon Releases](https://github.com/JuhaniLehtimaeki/Harpoon/releases/latest).
   Download the ARM64 Harpoon RPM for Sailfish OS 5.1 and later.
2. Enable **Allow untrusted software** in **Settings → Untrusted software**.
   Open the downloaded RPM in **Settings → Transfers** and confirm installation.
   See the [Harpoon installation guide](https://github.com/JuhaniLehtimaeki/Harpoon#installing).
3. Open Harpoon, pull down its app list and choose **Add app**. Paste
   `https://github.com/newuser124531/harbour-folio`.
4. Open the entry for this repository and tap **Install**. Return to the same
   entry for updates. Enable prereleases in its settings to install a test
   build.
5. If your existing entry uses the old repository address or is pinned to
   `harbour-officefish`, track the new URL and enable prereleases in the
   new entry. Use the direct RPM upgrade below if Harpoon cannot install
   the renamed package.

## Direct from GitHub

1. Open [the latest stable release](https://github.com/newuser124531/harbour-folio/releases/latest)
   or the [0.2.22 prerelease](https://github.com/newuser124531/harbour-folio/releases/tag/v0.2.22)
   on your phone and download its ARM64 RPM. Releases before 0.2.22 use the
   old package name. The [release history](https://github.com/newuser124531/harbour-folio/releases)
   lists earlier releases.
2. If the release includes `SHA256SUMS`, compare the RPM's SHA-256 digest
   with its entry in that file. Use `sha256sum` on Sailfish OS or Linux, or
   `shasum -a 256` on macOS.
3. Enable **Allow untrusted software** in **Settings → Untrusted software**,
   then tap the downloaded RPM in **Settings → Transfers** and confirm.
   See [Sailfish OS package installation help](https://docs.sailfishos.org/Support/Help_Articles/System_Monitor/).
4. Open **Folio** from the app grid. Repeat with a newer RPM to update.
   You can turn off **Allow untrusted software** after manual installation.

To upgrade manually from a device terminal, run
`devel-su rpm -Uvh ~/Downloads/harbour-folio-0.2.22-1.aarch64.rpm`
with the verified RPM. This performs the package replacement in one
transaction. If you had set Folio as the default for a file type, choose
**Folio** again in the native chooser if prompted.

See [Development](../DEVELOPMENT.md) for building from the matching source
archive and installing over SSH.
