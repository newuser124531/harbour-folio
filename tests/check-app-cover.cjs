'use strict';

const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { runInNewContext } = require('node:vm');

const qml = name => readFileSync(join(__dirname, '..', 'qml', name), 'utf8');
const app = qml('harbour-folio.qml');
const cover = qml('FolioCover.qml');
const librarySource = qml('LibraryPage.qml');
const open = app.match(/    function openFromCover\(create\) \{[\s\S]*?\n    \}/)[0];
const navigate = librarySource.match(/    function showFileAction\(create, returnTo\) \{[\s\S]*?\n    \}/)[0];
const capture = app.match(/            function captureCover\(\) \{[\s\S]*?\n            \}/)[0];
const calls = [];
const library = {};
const editor = { prepareCoverAction: () => calls.push(['prepare editor']) };
const context = {
    library, editor: null, coverActionsAvailable: true, picker: 'picker', newFile: 'create',
    pageStack: {
        currentPage: library,
        push: target => calls.push(['push', target]),
        replaceAbove: (base, target) => calls.push(['replace', base, target])
    },
    activate: () => calls.push(['activate'])
};
runInNewContext(`${open}\n${navigate}`, context);
library.showFileAction = context.showFileAction;
context.openFromCover(false);
assert.deepEqual(calls.splice(0), [['push', 'picker'], ['activate']]);
context.editor = editor;
context.pageStack.currentPage = {};
context.openFromCover(true);
assert.deepEqual(calls.splice(0), [['prepare editor'], ['replace', editor, 'create'], ['activate']]);
context.coverActionsAvailable = false;
context.openFromCover(false);
assert.deepEqual(calls.splice(0), [['activate']]);

let completeGrab;
const page = {
    opened: true, sessionId: 'document-a', coverStill: '', canCaptureCover: true,
    source: false, coverCapturePending: false, Qt: { size: (width, height) => [width, height] },
    office: { retainCoverStill: (session, image) => image ? `image://harbour-folio/${session}-${image}` : '' },
    canvas: { visible: true, width: 500, height: 1000, grabToImage: (done, size) => {
        assert.deepEqual(size, [160, 320]);
        completeGrab = done;
        return true;
    } }
};
page.page = page;
runInNewContext(capture, page);
page.captureCover();
assert.equal(page.coverCapturePending, true);
const firstGrab = completeGrab;
page.captureCover();
assert.equal(completeGrab, firstGrab);
page.sessionId = 'document-b';
completeGrab({ image: 'old' });
assert.equal(page.coverStill, '');
page.captureCover();
completeGrab({ image: 'current' });
assert.equal(page.coverStill, 'image://harbour-folio/document-b-current');
assert.equal(page.coverCapturePending, false);
page.captureCover();
completeGrab({ image: null });
assert.equal(page.coverStill, 'image://harbour-folio/document-b-current');
assert.equal([...app.matchAll(/onSessionIdChanged:/g)].length, 1);
assert.match(app, /onSessionIdChanged:\s*\{\s*coverStill = ""/);
assert.match(app, /Loader \{\s*anchors\.fill: parent\s*source: "FolioCover\.qml"\s*asynchronous: true/);
assert.match(app, /return folioWindow\.editor \? folioWindow\.editor\.coverStill : ""/);
assert.match(app, /CoverActionList \{\s*enabled: folioWindow\.coverActionsAvailable\s*iconBackground: true/);
assert.match(app, /icon-m-folder"\s*onTriggered: folioWindow\.openFromCover\(false\)/);
assert.match(app, /icon-cover-new"\s*onTriggered: folioWindow\.openFromCover\(true\)/);
assert.doesNotMatch(cover, /CoverActionList\s*\{/);
assert.match(app, /canCaptureCover: opened && Qt\.application\.state === Qt\.ApplicationActive/);
assert.match(app, /coverActionsAvailable: !!library && !!pageStack && !pageStack\.busy/);
assert.match(cover, /source: cover\.documentStill/);
assert.match(cover, /showingDocument: still\.status === Image\.Ready/);
assert.match(cover, /source: "\.\.\/harbour-folio\.svg"/);
console.log('The app cover keeps the current document still behind the Folio icon and native actions.');
