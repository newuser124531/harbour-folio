'use strict';

const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');

const [root, archiveListing, payloadListing, rpmHeader, version, release, harbour = '0'] = process.argv.slice(2);
const source = fs.readFileSync(archiveListing, 'utf8').trimEnd().split('\n');
const payload = fs.readFileSync(payloadListing, 'utf8').trimEnd().split('\n');
const header = fs.readFileSync(rpmHeader, 'utf8').trimEnd().split('\n');

assert.deepEqual(header, [
    'harbour-folio', version, release, 'aarch64', 'harbour-folio-build',
    'https://github.com/newuser124531/harbour-folio'
]);

const personal = [
    /\b(?:10\.\d{1,3}\.\d{1,3}\.\d{1,3}|192\.168\.\d{1,3}\.\d{1,3}|172\.(?:1[6-9]|2\d|3[01])\.\d{1,3}\.\d{1,3})\b/,
    /(?:\/Users\/|\/home\/)(?!defaultuser(?:\/|\b))[A-Za-z][\w.-]*\//,
    /[\w.+-]+@(?:proton\.me|protonmail\.com|pm\.me)\b/i
];

function checkPaths(list, prefix) {
    for (const entry of list) {
        assert.ok(entry.startsWith(prefix), 'Unexpected package path');
        assert.ok(!/(?:^|\/)\.\.(?:\/|$)|(?:^|\/)(?:\.git|\.DS_Store|ASC\.ttf)(?:\/|$)/.test(entry),
                  'Archive contains an excluded path');
        assert.ok(!personal.some(test => test.test(entry)), 'Archive pathname contains private metadata');
    }
}

const prefix = `Newuser-Folio-${version}/`;
checkPaths(source, prefix);
checkPaths(payload, '/usr/');
let files = 0;
for (const entry of source) {
    if (entry.endsWith('/'))
        continue;
    const relative = entry.slice(prefix.length);
    const data = fs.readFileSync(path.join(root, relative));
    ++files;
    // Third-party source is pinned and carries its own author and test data.
    if (!relative.startsWith('third_party/') && !data.includes(0)) {
        const text = data.toString('utf8');
        assert.ok(!personal.some(test => test.test(text)), `Private metadata in ${relative}`);
    }
}
assert.ok(payload.includes('/usr/bin/harbour-folio'), 'The native executable is missing');
assert.ok(payload.includes('/usr/share/applications/harbour-folio.desktop'), 'The launcher is missing');
const appRoot = '/usr/share/harbour-folio';
const isHarbour = harbour === '1';
const notices = isHarbour ? `${appRoot}/licences` : '/usr/share/licenses/harbour-folio';
const converter = isHarbour ? `${appRoot}/libexec/engine/x2t` : '/usr/libexec/harbour-folio/engine/x2t';
assert.ok(payload.includes(`${notices}/UPSTREAM.md`), 'Source notices are missing');
assert.ok(payload.includes(`${notices}/artwork/CC-BY-3.0.txt`), 'Artwork licence is missing');
if (isHarbour) {
    const launcher = new Set([
        '/usr/bin/harbour-folio', '/usr/share/applications/harbour-folio.desktop',
        '/usr/share/icons/hicolor/86x86/apps/harbour-folio.png'
    ]);
    assert.ok(payload.every(item => item === appRoot || item.startsWith(`${appRoot}/`) || launcher.has(item)),
              'Harbour payload installs outside the allowed application paths');
    assert.ok(payload.includes(`${appRoot}/lib/libeoengine.so`), 'The private engine library is missing');
    assert.ok(payload.includes(`${appRoot}/lib/libatomic.so.1`), 'The private atomic runtime is missing');
    assert.ok(payload.includes(`${notices}/gcc-runtime/SOURCE.txt`), 'The atomic runtime source reference is missing');
}
assert.ok(payload.includes('/usr/share/harbour-folio/qml/harbour-folio.qml'), 'The main QML file is missing');
assert.ok(payload.includes('/usr/share/icons/hicolor/86x86/apps/harbour-folio.png'), 'The Folio launcher icon is missing');
assert.ok(payload.includes('/usr/share/harbour-folio/harbour-folio.svg'), 'The Folio vector logo is missing');
assert.ok(payload.includes(converter), 'The native converter is missing');
assert.ok(payload.includes(converter.replace(/x2t$/, 'qpdf')), 'The PDF page assembler is missing');
assert.ok(payload.includes(converter.replace(/x2t$/, 'folio-dictionary-fetch')), 'The spelling dictionary helper is missing');
assert.ok(payload.includes(`${notices}/qpdf/LICENSE.txt`), 'The PDF page assembler licence is missing');
for (const file of ['LICENSE.md', 'README.ijg', 'SOURCE.txt']) {
    assert.ok(payload.includes(`${notices}/libjpeg-turbo/${file}`), `Missing JPEG notice: ${file}`);
}
assert.ok(!payload.some(item => /(?:^|\/)harbour-officefish(?:\.desktop|\.png)?(?:\/|$)/.test(item)),
          'An old package path remains in the RPM');
assert.ok(!payload.some(item => /\.(apk|dex)$/i.test(item)), 'Unexpected Android component');
console.log(`Verified ${files} source files, RPM metadata and ${payload.length} payload paths.`);
