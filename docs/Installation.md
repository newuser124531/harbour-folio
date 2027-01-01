# Installation and updates

Newuser Folio targets Sailfish OS 5.2 on 64-bit ARM devices (`aarch64`).
Check your Sailfish OS version in **Settings → About product**.
Close Folio before updating. Its settings, recent files and recovery drafts
use the same locations across Folio upgrades.

## Harpoon

1. On the phone, open [Harpoon Releases](https://github.com/JuhaniLehtimaeki/Harpoon/releases/latest).
   Download the ARM64 Harpoon RPM for Sailfish OS 5.1 and later.
2. Enable **Allow untrusted software** in **Settings → Untrusted software**.
   Open the downloaded RPM in **Settings → Transfers** and confirm installation.
   See the [Harpoon installation guide](https://github.com/JuhaniLehtimaeki/Harpoon#installing).
3. Open Harpoon, pull down its app list and choose **Add app**. Paste
   `https://github.com/newuser124531/harbour-folio`.
4. Open the entry for this repository and tap **Install** or **Update**.
   To test 1.0.0, enable **Include prereleases**, refresh the entry and
   confirm that the offered version is `1.0.0-1`.
5. If Harpoon tracks the old OfficeFish repository address, use the Folio
   URL above. If the installed package is still `harbour-officefish`,
   follow the migration steps below first.

## Direct from GitHub

1. Open [the latest stable release](https://github.com/newuser124531/harbour-folio/releases/latest)
   or the [1.0.0 Harbour candidate](https://github.com/newuser124531/harbour-folio/releases/tag/v1.0.0)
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

To install or upgrade to the candidate from a device terminal, run
`devel-su rpm -Uvh ~/Downloads/harbour-folio-1.0.0-1.aarch64.rpm`
with the verified RPM. Follow the [Harbour device checklist](Harbour-QA.md#device-checklist)
before submitting the candidate to the Store.

## Migrate from OfficeFish

If `rpm -q harbour-officefish` reports an installed version, close the app
and install the ARM64 RPM from [v0.2.22](https://github.com/newuser124531/harbour-folio/releases/tag/v0.2.22).
This transition RPM replaces `harbour-officefish` with `harbour-folio` in one
upgrade and preserves the existing app data. Check that `rpm -q harbour-folio`
reports the new package, then update to the candidate. If Sailfish asks for a
default app for a file type, choose **Folio** again.

See [Development](../DEVELOPMENT.md) for building from the matching source
archive and installing over SSH.
