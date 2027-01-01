'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');

const source = fs.readFileSync(process.argv[2], 'utf8');
const props = {
    mergeFormatting: 1, destinationFormatting: 2, sourceformatting: 3,
    pasteOnlyValues: 4, pasteOnlyFormula: 5, pasteOnlyFormating: 6, transpose: 7,
    valueNumberFormat: 8, formulaNumberFormat: 9, formulaWithoutBorders: 10, formulaColumnWidth: 11
};
const helper = {
    specialPasteStart: false,
    pasteStart: false,
    specialPasteProps: null,
    Special_Paste_Start() { this.specialPasteStart = true; },
    Special_Paste_End() { this.specialPasteStart = false; }
};
const calls = [];
const env = {
    Asc: {
        c_oSpecialPasteProps: props,
        SpecialPasteProps: class { asc_setProps(value) { this.value = value; } }
    },
    AscCommon: {g_specialPasteHelper: helper},
    clipboardFormat: {Internal: 1, Text: 2},
    engine: {finishComposingText() {}},
    edit: fn => fn,
    api: {
        asc_PasteData(format, data, aux, text, currentPoint, completed) {
            calls.push([format, data, helper.specialPasteProps]);
            helper.specialPasteProps = null;
            helper.Special_Paste_End();
            completed(true);
        }
    },
    isPresentation: false,
    runTimers() {},
    lastWarning: null
};

function load(name) {
    const start = source.indexOf(`engine["${name}"] = function`);
    const wrapped = source.indexOf(`engine["${name}"] = edit(function`);
    const index = start >= 0 ? start : wrapped;
    assert.ok(index >= 0);
    const end = source.indexOf(start >= 0 ? '\n\t};' : '\n\t});', index);
    assert.ok(end > index);
    vm.runInNewContext(source.slice(index, end + (start >= 0 ? 4 : 5)), env);
}

load('pasteStyled');
load('pasteWorksheet');
env.engine.pasteStyled('keep', 'text', 'binary');
env.engine.pasteStyled('merge', 'text', 'binary');
env.isPresentation = true;
// The native bridge closes over the editor kind. Reload it with a presentation.
load('pasteStyled');
env.engine.pasteStyled('keep', 'text', 'binary');
env.engine.pasteStyled('merge', 'text', 'binary');
assert.deepEqual(calls.map(x => x[2]), [null, props.mergeFormatting, props.sourceformatting, props.destinationFormatting]);

calls.length = 0;
const spreadsheet = {
    values: 'pasteOnlyValues', formulas: 'pasteOnlyFormula', formats: 'pasteOnlyFormating',
    transpose: 'transpose', valuesNumberFormat: 'valueNumberFormat', formulasNumberFormat: 'formulaNumberFormat',
    withoutBorders: 'formulaWithoutBorders', withColumnWidths: 'formulaColumnWidth'
};
for (const mode of Object.keys(spreadsheet))
    env.engine.pasteWorksheet(mode, 'text', 'binary');
assert.deepEqual(calls.map(x => x[2].value), Object.values(spreadsheet).map(x => props[x]));
assert.throws(() => env.engine.pasteWorksheet('formulas', 'text', ''), /worksheet range/);
assert.throws(() => env.engine.pasteWorksheet('constructor', '', 'binary'), /Unknown worksheet paste option/);

env.api.asc_PasteData = function() {};
assert.throws(() => env.engine.pasteStyled('merge', '', 'binary'), /could not paste/);
assert.equal(helper.specialPasteStart, false);
assert.equal(helper.specialPasteProps, null);
console.log('Document and worksheet paste modes verified.');
