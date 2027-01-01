%bcond_with harbour

Name:           harbour-folio
Version:        1.0.3
Release:        1
Summary:        Newuser Folio, an offline office suite for Sailfish OS
License:        AGPL-3.0-only
URL:            https://github.com/newuser124531/harbour-folio
Source0:        Newuser-Folio-%{version}.tar.gz
ExclusiveArch:  aarch64
%if %{without harbour}
Provides:       harbour-officefish = %{version}-%{release}
Obsoletes:      harbour-officefish < 0.2.22
%endif
BuildRequires:  cmake
BuildRequires:  gcc-c++
BuildRequires:  ninja
BuildRequires:  pkgconfig(sailfishapp)
BuildRequires:  zlib-devel
BuildRequires:  pkgconfig(Qt5Core)
BuildRequires:  pkgconfig(Qt5DBus)
BuildRequires:  pkgconfig(Qt5Gui)
BuildRequires:  pkgconfig(Qt5Network)
BuildRequires:  pkgconfig(Qt5Qml)
BuildRequires:  pkgconfig(Qt5Quick)
Requires:       sailfishsilica-qt5
%if %{without harbour}
Requires:       sailfish-components-pickers-qt5
Requires:       declarative-transferengine-qt5
%endif
Requires:       qt5-qtdeclarative-import-multimedia
%global debug_package %{nil}
%if %{with harbour}
%global folio_runtime_path share/%{name}/libexec/engine
%global folio_library_path share/%{name}/lib
%global folio_licence_path share/%{name}/licences
# Suppress metadata only for SONAMEs bundled and checked in the private library directory.
%global __provides_exclude_from ^%{_prefix}/%{folio_library_path}/
%global __requires_exclude %{_officefish_private_requires}
%else
%global folio_runtime_path libexec/%{name}/engine
%global folio_library_path %{folio_runtime_path}
%global folio_licence_path share/licenses/%{name}
%endif

%description
Newuser Folio uses the on-device Euro-Office engine and Sailfish Silica controls.
It opens and edits local office documents without a network service.
The bundled components retain their own licences, which are installed
with the upstream source references.

%prep
%setup -q -n Newuser-Folio-%{version}

%build
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=%{_prefix} \
    -DOFFICEFISH_VENDOR=%{_officefish_vendor} -DOFFICEFISH_LICENCE_DIR=%{_officefish_licences} \
    -DOFFICEFISH_RUNTIME_DIR=%{_officefish_runtime} -DEO_ENGINE_TOOLS=ON \
    -DOFFICEFISH_ENGINE_SOURCE=%{_officefish_engine_source} \
    -DFOLIO_ENGINE_PATH=%{folio_runtime_path} -DFOLIO_LIBRARY_PATH=%{folio_library_path} \
    -DFOLIO_LICENCE_PATH=%{folio_licence_path} -DFOLIO_HARBOUR=%{with harbour} \
    -DFOLIO_RUNTIME_LIBRARIES=%{?_officefish_runtime_libraries}
cmake --build build --parallel 2

%install
DESTDIR=%{buildroot} cmake --install build
%if %{with harbour}
# Sharing is implicit in the base Sailjail profile. Preserve the chooser and app identity.
sed -i '/^Permissions=/s/;Sharing;/;/' %{buildroot}%{_datadir}/applications/%{name}.desktop
%endif

%check
bash scripts/desktop-mime.sh --check
cmake --build build --parallel 2 --target officefish-format-checks officefish-input-checks officefish-system-checks \
    officefish-engine-converter-check folio-review-checks folio-proofing-checks
./build/officefish-format-checks "$PWD"
./build/officefish-input-checks
./build/officefish-system-checks
./build/folio-proofing-checks
./build/folio-review-checks build/redaction-check.pdf
qpdf="%{buildroot}%{_prefix}/%{folio_runtime_path}/qpdf"
"$qpdf" --check build/redaction-check.pdf
"$qpdf" --empty --pages build/redaction-check.pdf 2 build/redaction-check.pdf 1 -- build/merge-check.pdf
test "$("$qpdf" --show-npages build/merge-check.pdf)" = 2
"$qpdf" build/merge-check.pdf --pages . 2-2 -- build/extract-check.pdf
test "$("$qpdf" --show-npages build/extract-check.pdf)" = 1
"%{_officefish_node}" tests/check-page-anchor.cjs qml/DocumentCanvas.qml qml/harbour-folio.qml
"%{_officefish_node}" tests/check-picture-picker.cjs
"%{_officefish_node}" tests/check-app-cover.cjs
"%{_officefish_node}" tests/check-presentation.cjs qml/PresentationNavigation.js
"%{_officefish_node}" tests/check-word-tools.cjs src/word-tools.js
"%{_officefish_node}" tests/check-spelling.cjs "%{_officefish_engine_source}/src/engine.js"
"%{_officefish_node}" tests/check-paste-options.cjs "%{_officefish_engine_source}/src/engine.js"
"%{_officefish_node}" tests/check-offline-tools.cjs packaging/patches/offline-tools.patch
"%{_officefish_node}" tests/check-pdf-object-controls.cjs packaging/patches/editor-interactions.patch
"%{_officefish_node}" tests/check-pdf-direct-editing.cjs "%{_officefish_engine_source}/src/pdf.js"
"%{_officefish_node}" tests/check-slide-object-editing.cjs "%{_officefish_engine_source}/src/engine.js"
"%{_officefish_node}" tests/check-drawing-tracks.cjs "%{_officefish_engine_source}/src/engine.js" "%{_officefish_engine_source}/src/pdf.js"
%if %{with harbour}
: > folio-ldd.txt
for elf in "%{buildroot}%{_bindir}/%{name}" "%{buildroot}%{_prefix}/%{folio_runtime_path}/x2t" "%{buildroot}%{_prefix}/%{folio_runtime_path}/qpdf" \
           "%{buildroot}%{_prefix}/%{folio_runtime_path}/folio-dictionary-fetch" \
           "%{buildroot}%{_prefix}/%{folio_library_path}"/lib*.so*; do
    if [ -L "$elf" ]; then continue; fi
    printf '%s\n' "$elf" >> folio-ldd.txt
    env -u LD_LIBRARY_PATH ldd "$elf" >> folio-ldd.txt
done
cat folio-ldd.txt
if grep -q 'not found' folio-ldd.txt ||
   grep -F 'libatomic.so.1 => ' folio-ldd.txt | grep -Fv "%{buildroot}%{_prefix}/"; then
    exit 1
fi
%endif
bash tests/check-rpm-licences.sh "%{buildroot}%{_prefix}/%{folio_runtime_path}" \
    "%{buildroot}%{_prefix}/%{folio_licence_path}"
bash tests/smoke.sh "%{buildroot}%{_prefix}/%{folio_runtime_path}" \
    "$PWD/build/upstream-engine/eo-render" "%{_officefish_vendor}/document-templates" \
    "%{_officefish_node}" "$PWD/build/officefish-engine-converter-check" \
    "%{buildroot}%{_prefix}/%{folio_library_path}"

%if %{without harbour}
%posttrans
# Stop the watcher left running by older packages in an active Sailfish session.
if command -v systemctl >/dev/null 2>&1 && command -v runuser >/dev/null 2>&1 \
        && uid=$(id -u defaultuser 2>/dev/null); then
    runtime=/run/user/$uid
    bus=$runtime/dbus/user_bus_socket
    [ -S "$bus" ] || bus=$runtime/bus
    if [ -S "$bus" ]; then
        user_systemctl() {
            runuser -u defaultuser -- env XDG_RUNTIME_DIR="$runtime" DBUS_SESSION_BUS_ADDRESS="unix:path=$bus" \
                systemctl --user "$@"
        }
        if user_systemctl --quiet is-active officefish-android-import.path officefish-android-import.service; then
            user_systemctl stop officefish-android-import.path officefish-android-import.service || :
        fi
        user_systemctl daemon-reload || :
    fi
fi

%endif

%files
%{_bindir}/%{name}
%if %{without harbour}
%{_prefix}/libexec/%{name}
%endif
%{_datadir}/%{name}
%{_datadir}/applications/%{name}.desktop
%{_datadir}/icons/hicolor/86x86/apps/%{name}.png
%if %{without harbour}
%license %{_prefix}/%{folio_licence_path}
%endif
