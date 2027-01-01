'use strict';

const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { runInContext, createContext } = require('node:vm');

const qml = file => readFileSync(join(__dirname, '..', 'qml', file), 'utf8');
const editor = qml('harbour-folio.qml');
const launch = editor.match(/            function pickPicture\(\) \{[\s\S]*?\n            \}/);
const choose = qml('CommandSearch.qml').match(/onClicked: \{([\s\S]*?)\n            \}/);
const select = editor.match(/id: picturePicker[\s\S]*?onSelectedContentPropertiesChanged: \{([\s\S]*?)\n                    \}/);
assert.ok(launch && choose && select);
assert.match(editor, /add\("picture"[\s\S]*?pickPicture, "image photo", true\)/);

const page = {};
const picturePicker = {};
const submenu = {};
const calls = [];
const edits = [];
const context = createContext({
    page, picturePicker, pageIndex: 3, slide: false, pdf: false,
    resumeTypingFromPanel: true, activePanel: {},
    Qt: { inputMethod: { hide() {} } },
    office: { edit: (command, args) => edits.push([command, Array.from(args)]) },
    pageStack: {
        currentPage: page,
        push: (picker, properties) => calls.push(['push', picker, properties.insertionPage]),
        replaceAbove: (base, picker, properties) => calls.push(['replace', base, picker, properties.insertionPage]),
        pop: () => calls.push(['pop'])
    }
});

runInContext(launch[0], context);
context.pickPicture();
assert.deepEqual(calls.splice(0), [['push', picturePicker, -1]]);
assert.equal(context.activePanel, null);
assert.equal(context.resumeTypingFromPanel, false);

context.pdf = true;
context.pageStack.currentPage = submenu;
context.pickPicture();
assert.deepEqual(calls.splice(0), [['replace', page, picturePicker, 3]]);

context.pdf = false;
context.slide = true;
context.modelData = { handlesNavigation: true, run: context.pickPicture };
runInContext(choose[1], context);
assert.deepEqual(calls.splice(0), [['replace', page, picturePicker, 3]]);
context.modelData = { run: () => calls.push(['command']) };
runInContext(choose[1], context);
assert.deepEqual(calls.splice(0), [['pop'], ['command']]);

context.insertionPage = 3;
context.selectedContentProperties = null;
runInContext(select[1], context);
assert.deepEqual(edits, []);
context.selectedContentProperties = { filePath: '/downloads/Test picture.JPG' };
runInContext(select[1], context);
assert.deepEqual(edits, [['insertPicture', ['/downloads/Test picture.JPG', 3]]]);
console.log('Picture chooser uses one navigation action and passes the selected path and target page.');
