# Newuser Folio

<img src="packaging/harbour-folio.svg" width="96" height="96" alt="Newuser Folio icon">

Newuser Folio, formerly OfficeFish, is a native, offline office suite for
Sailfish OS. Create, read and edit local documents, spreadsheets,
presentations, PDFs and source files. The launcher shows **Folio**.

## Screenshots

<p>
  <a href="screenshots/folio/01-document.png"><img src="screenshots/folio/01-document.png" width="190" alt="Editing a formatted document in Folio"></a>
  <a href="screenshots/folio/02-spreadsheet.png"><img src="screenshots/folio/02-spreadsheet.png" width="190" alt="Working with a spreadsheet and chart in Folio"></a>
  <a href="screenshots/folio/03-pdf.png"><img src="screenshots/folio/03-pdf.png" width="190" alt="Reading a PDF with highlights and notes in Folio"></a>
</p>

[Screenshot files and sample documents](screenshots/folio/README.md)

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

Folio targets Sailfish OS 5.2 on ARM64. For an upgrade from 1.0.3 or earlier, see
[how to copy your previous Folio profile](docs/Installation.md#copy-your-previous-folio-profile).

### Harpoon

1. Download the Harpoon RPM for your device from [Harpoon releases](https://github.com/JuhaniLehtimaeki/Harpoon/releases), then open it in Sailfish OS to install Harpoon.
2. Open Harpoon, pull down the app list, choose **Add app** and enter `https://github.com/newuser124531/harbour-folio`.
3. Refresh the Folio entry, then choose **Install** or **Update**.

### GitHub directly

Download the `harbour-folio` ARM64 RPM, verify it against the release's `SHA256SUMS` file and open it in Sailfish OS to install it. [Latest stable release](https://github.com/newuser124531/harbour-folio/releases/latest)

[Installation and updates](docs/Installation.md)

## Getting Started

Open **Folio** from the app grid and choose **Open file**, **Create document**
or a recent file. Find **Example documents** in the library’s pull-down menu.
Tap **Edit** to make changes and **Done** to return to reading. The
[user guide](docs/User-guide.md) covers the editor, file options and common workflows.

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
| [Screenshots](#screenshots) | [Maintenance](DEVELOPMENT.md#maintenance) |
| [Language coverage](docs/Languages.md) | [Dependencies](UPSTREAM.md) |
| [Compatibility](docs/Compatibility.md) | [Contributing](CONTRIBUTING.md) |
| [Privacy](docs/Privacy.md) | [Security](SECURITY.md) |
| | [Harbour listing](docs/Harbour-listing.md) · [QA notes](docs/Harbour-QA.md) |

[Changelog](CHANGELOG.md) · [Third-party notices](UPSTREAM.md)
