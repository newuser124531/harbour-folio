# Architecture

Newuser Folio uses Sailfish Silica and Qt Quick for its native interface. A
C++ worker manages Euro-Office sessions and the local converter. Source
files have a separate editor with local parsing and previews.

## Native integration

The desktop entry registers supported MIME types for **Open with** and
Sailfish sharing. The app grid and file chooser run the Folio executable
directly, so the launcher does not need to resolve a D-Bus service to start
it. Folio forwards launch requests to its existing window over the same
session D-Bus endpoint that native callers can use. The app needs read
access to any file it is asked to open.

| D-Bus field | Value |
| --- | --- |
| Service | `newuser124531.harbour-folio` |
| Object | `/newuser124531/harbour_folio` |
| Interface | `org.freedesktop.Application` |
| Method | `Open(as uris, a{sv} platform_data)` |

The package, Qt application and Sailjail profile use `harbour-folio`. The
cover keeps a single still in the app's memory and clears it when the
document closes or changes. Silica draws the two cover actions over the
preview, and the Folio icon moves from the centre to a corner when a
preview is visible. [Profile migration](Installation.md#copy-your-previous-folio-profile)

## Source layout

- `qml/` contains the Silica launcher, editor and document controls.
- `src/activation.cpp` handles incoming local files. `src/office.cpp` exposes
  document state and render tiles to QML. `src/documentworker.cpp` owns the
  editor engine on a worker thread and handles saves and conversion.
- `src/sourcefile.cpp` and `src/sourcestyler.cpp` handle source files and
  Markdown. Third-party parsers and their notices are in `third_party/`.
- `src/recovery.cpp` owns the private draft store. Each checkpoint writes
  the document before atomically updating its manifest. Recovery keeps the
  original file's fingerprint and excludes passwords from the manifest.
- `packaging/` defines the package and desktop integration. The RPM spec
  defines the release version, build checks and runtime dependencies.
- `scripts/` stages dependencies, builds the RPM and publishes releases.
  `tests/` contains format round-trip checks and PDF editing fixtures.

The worker serialises engine access and stages writes before committing
them. The UI receives state and images through queued signals. Both existing
file replacement and creation of a new copy take place on the destination
filesystem.

See [Upstream sources and licences](../UPSTREAM.md) for the engine versions
and [Privacy](Privacy.md) for data and permissions.
