# Shared by the build and publishing scripts. The RPM spec defines the version.
project=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
name=harbour-folio
spec="$project/packaging/$name.spec"
version=$(awk '/^Version:/ {print $2; exit}' "$spec")
release=$(awk '/^Release:/ {print $2; exit}' "$spec")
rpm="$name-$version-$release.aarch64.rpm"
archive_root="Newuser-Folio-$version"
source_archive="$archive_root-source.tar.gz"
source_paths=(.gitattributes .gitignore CMakeLists.txt LICENSE README.md DEVELOPMENT.md UPSTREAM.md CHANGELOG.md CONTRIBUTING.md SECURITY.md
              docs packaging qml scripts src tests third_party translations)
