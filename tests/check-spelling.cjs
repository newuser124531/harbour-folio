'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');

const script = fs.readFileSync(process.argv[2], 'utf8');
const bridge = script.match(/\tvar spelling = \{[^]*?(?=\n\t\/\/ Text of a page)/)[0];
const state = script.match(/\tengine\["spellState"\] = function \(\) \{[^]*?\n\t\};/)[0];
const engine = {};
const word = 'portuguêz';
let checked = false;
let waiting = false;
let selection;
let variants;
let replaced;
const manager = {
    Active: 1, Use: true, CheckPara: {}, IsOn: () => true,
    IsErrorsExceed: () => false, IsWaitingParagraph: () => waiting
};
const checker = {
    ResetElementsWithCurrentState() {},
    Check(id, includeCurrentWord) {
        assert.equal(includeCurrentWord, true);
        waiting = true;
        api.SpellCheckApi.spellCheck({type: 'spell', usrWords: [word], usrLang: [2070]});
    }
};
const paragraph = {ContinueSpellCheck: () => true, GetSpellChecker: () => checker};
const logicDocument = {
    GetSpellCheckManager: () => manager,
    GetCurrentParagraph: () => paragraph,
    Document_UpdateInterfaceState() {
        if (!checked) return;
        if (!variants)
            api.SpellCheckApi.spellCheck({type: 'suggest', usrWords: [word], usrLang: [2070]});
        selection = {Word: word, Variants: variants};
    }
};
const api = {
    SpellCheck_CallBack(result) {
        if (result.type === 'spell') {
            waiting = false;
            checked = !result.usrCorrect[0];
        } else {
            variants = result.usrSuggest[0];
        }
    },
    asc_replaceMisspelledWord(variant, target) {
        assert.equal(target.Word, word);
        replaced = variant;
    }
};
vm.runInNewContext(bridge + '\n' + state, {
    engine, api, logicDocument, isPresentation: false,
    allPagesChanged() {}, selectedElement: () => selection,
    Asc: {c_oAscTypeSelectElement: {SpellCheck: 'spell'}}
});
engine.setSpellLanguages([2057, 2070, 1025], {1: 1025, 9: 2057});
assert.equal(api.SpellCheckApi.checkDictionary(1033), true);
assert.equal(api.SpellCheckApi.checkDictionary(3073), true);
assert.equal(api.SpellCheckApi.checkDictionary(2070), true);
assert.equal(api.SpellCheckApi.checkDictionary(1036), false);
engine.setSpellLanguages([1033, 2070], {9: 2057});
assert.equal(api.SpellCheckApi.checkDictionary(1033), true);
assert.equal(api.SpellCheckApi.checkDictionary(2057), false);
manager.CheckPara = {next: paragraph};
assert.equal(engine.spellState().pending, true);
manager.CheckPara = {};

engine.checkSpellingAtCursor();
assert.equal(engine.spellState().pending, true);
const [spell] = JSON.parse(engine.takeSpellRequests());
assert.equal(spell.type, 'spell');
assert.deepEqual(spell.usrLang, [2070]);
engine.spellResults(JSON.stringify([{...spell, usrCorrect: [false]}]));
assert.equal(engine.spellState().word.variants, null);
const [suggest] = JSON.parse(engine.takeSpellRequests());
assert.equal(suggest.type, 'suggest');
assert.deepEqual(suggest.usrLang, [2070]);
engine.spellResults(JSON.stringify([{...suggest, usrSuggest: [['português']]}]));
assert.equal(engine.spellState().pending, false);
assert.equal(engine.spellState().word.variants[0], 'português');
engine.replaceMisspelled('português');
assert.equal(replaced, 'português');
console.log('Spelling checks the current word, requests suggestions after a spelling result and applies a correction.');
