# Newuser Folio

<img src="packaging/harbour-folio.svg" width="96" height="96" alt="Newuser Folio icon">

Newuser Folio, formerly OfficeFish, is a native, offline office suite for
Sailfish OS. Create, read and edit local documents, spreadsheets,
presentations, PDFs and source files from a single library.

The [1.0.1 Harbour candidate](https://github.com/newuser124531/harbour-folio/releases/tag/v1.0.1)
is for device testing through Harpoon.

## Features

- Format text documents, work with tables, and review comments and changes.
- Edit spreadsheets with formulas, cross-sheet references and charts.
- Create and present slide decks, edit speaker notes and export PDF handouts.
- Read and annotate PDFs, fill supported forms and add a drawn signature.
- Edit text, Markdown and source files with syntax highlighting and local
  diagnostics. Preview Markdown and HTML offline.
- Resume reading from the last position, recover unsaved drafts and share
  files through Sailfish OS.

See [Compatibility](docs/Compatibility.md) for the supported formats and save options.

## Installation

Folio targets Sailfish OS 5.2 on ARM64. If you still have the original
`harbour-officefish` package, follow the [OfficeFish migration guide](docs/Installation.md#migrate-from-officefish).

### Harpoon

1. Download the Harpoon RPM for your device from [Harpoon releases](https://github.com/JuhaniLehtimaeki/Harpoon/releases), then open it in Sailfish OS to install Harpoon.
2. Open Harpoon, pull down the app list, choose **Add app** and enter `https://github.com/newuser124531/harbour-folio`.
3. Select Newuser Folio and choose **Install** or **Update**. For test builds, enable **Include prereleases** for the entry and refresh it.

### GitHub directly

Open [GitHub Releases](https://github.com/newuser124531/harbour-folio/releases), choose the release or prerelease you want and download the `harbour-folio` RPM for your device. Verify it against the checksum supplied with that release and open it in Sailfish OS to install it.

[Installation and updates](docs/Installation.md)

## Getting Started

Open **Folio** from the app grid and choose **Open file**, **Create document**
or a recent file. Find **Example documents** in the library’s pull-down menu.
Tap **Edit** to make changes and **Done** to return to reading. The
[user guide](docs/User-guide.md) covers the editor, file options and common workflows.

[Screenshots from earlier releases](https://github.com/newuser124531/harbour-folio/tree/main/screenshots)

## Development and maintenance

I want to be transparent about my work on this app:

- I developed my contributions with AI assistance.
- I'm not a software developer by profession.
- I will maintain and update Newuser Folio.

That disclosure applies to my contributions.

Newuser Folio is provided as is, without warranty, to the extent permitted by applicable law. The [licence](LICENSE) sets out the warranty and liability terms.

Please report reproducible problems through [GitHub Issues](https://github.com/newuser124531/harbour-folio/issues). Include the app version, Sailfish OS version and steps to reproduce. Remove credentials and private account information before posting.

## Credits and licence

Newuser Folio is an independent, unofficial project. It uses Sailfish Silica,
Qt Quick, C++ and the [Euro-Office](https://github.com/Euro-Office) editing
engine, which is based on [ONLYOFFICE](https://github.com/ONLYOFFICE) by
Ascensio System SIA. Newuser Folio is unendorsed by Jolla, Euro-Office and
ONLYOFFICE. Trademarks and media rights belong to their respective owners.

Newuser Folio source is licensed under the GNU Affero General Public License
version 3 only (`AGPL-3.0-only`). Bundled components retain their own
licences and notices. See [LICENSE](LICENSE) and [UPSTREAM.md](UPSTREAM.md).

The app icon adapts Jolla’s Sailfish icon template under Creative Commons Attribution 3.0. [Artwork and attribution](docs/BRANDING.md)

## Documentation

[Documentation index](docs/README.md) · [Using Newuser Folio](docs/USING.md) · [Developing Newuser Folio](docs/DEVELOPING.md)

| Using Newuser Folio | Developing Newuser Folio |
| --- | --- |
| [Installation and updates](docs/Installation.md) | [Build and release](DEVELOPMENT.md) |
| [User guide](docs/User-guide.md) | [Architecture](docs/Architecture.md) |
| [Screenshots](https://github.com/newuser124531/harbour-folio/tree/main/screenshots) | [Maintenance](DEVELOPMENT.md#maintenance) |
| [Language coverage](docs/Languages.md) | [Dependencies](UPSTREAM.md) |
| [Compatibility](docs/Compatibility.md) | [Contributing](CONTRIBUTING.md) |
| [Privacy](docs/Privacy.md) | [Security](SECURITY.md) |
| | [Harbour listing](docs/Harbour-listing.md) · [QA notes](docs/Harbour-QA.md) |

[Changelog](CHANGELOG.md) · [Third-party notices](UPSTREAM.md)
