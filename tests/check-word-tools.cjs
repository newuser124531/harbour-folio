'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');

let watermark;
let dimensions;
let bookmarked;
let selection = [];
let hasSelection = false;
let locked = false;
let defaultLanguage = 2057;
let languageChanges = [];
const cursor = {};
function Fields() {}
for (const field of ['Api', 'Type', 'Text', 'IsDiagonal', 'Opacity', 'TextPr',
    'FontFamily', 'FontSize', 'Color', 'Width', 'Height'])
    Fields.prototype['put_' + field] = function (value) { this[field] = value; };
Fields.prototype.get_Type = function () { return this.Type || 'none'; };
Fields.prototype.get_Text = function () { return this.Text; };

const flow = {
    CurPage: 0,
    IsSelectionUse() { return hasSelection; },
    Document_Is_SelectionLocked() { return locked; },
    SaveDocumentState() { return cursor; },
    StartAction() { languageChanges.push('begin'); },
    MoveCursorToStartOfDocument() {},
    SelectAll() { languageChanges.push('select body'); },
    AddToParagraph(value) { languageChanges.push(value.Lang.Val); },
    GetDefaultLanguage() { return defaultLanguage; },
    SetDefaultLanguage(value) { defaultLanguage = value; },
    Recalculate() {},
    LoadDocumentState(state) { assert.equal(state, cursor); languageChanges.push('restore'); },
    UpdateSelection() {},
    UpdateInterface() {},
    FinalizeAction() { languageChanges.push('finish'); },
    GetPageContentFrame() { return {X: 0, Y: 0, XLimit: 150, YLimit: 200}; },
    GoToBookmark(anchor) { bookmarked = anchor; },
    Document_UpdateSelectionState() {},
    GetCurrentParagraph() {
        return {Get_ParaContentPos() {}, Get_XYByContentPos() { return {PageNum: 2, X: 14, Y: 42}; }};
    }
};
const api = {
    WordControl: {m_oLogicDocument: flow},
    getSelectedElements() { return selection; },
    SpellCheckApi: {restart() { languageChanges.push('restart'); }},
    put_TextPrLang(value) { languageChanges.push(value); },
    asc_GetWatermarkProps() { return watermark || new Fields(); },
    asc_SetWatermarkProps(value) { watermark = value; },
    asc_WatermarkRemove() { watermark = undefined; },
    get_OriginalSizeImage() { return {get_ImageWidth: () => 300, get_ImageHeight: () => 200}; },
    ImgApply(value) { dimensions = value; }
};
const editor = {finishComposingText() {}};
vm.runInNewContext(fs.readFileSync(process.argv[2], 'utf8'), {
    eoEngine: editor, Asc: {editor: api, CAscWatermarkProperties: Fields, CTextProp: Fields, asc_CImgProperty: Fields,
        c_oAscWatermarkType: {None: 'none', Text: 'text'}, c_oAscTypeSelectElement: {Image: 'image', Hyperlink: 'link'}},
    AscCommon: {asc_CTextFontFamily: Fields, CreateAscColorCustom: () => '#a2a2a2'},
    AscDFH: {historydescription_Document_SetTextLang: 1},
    AscCommonWord: {ParaTextPr: function (value) { this.Lang = value.Lang; }}
});
editor.proofingLanguage(2070);
assert.deepEqual(languageChanges, ['begin', 'select body', 2070, 'restart', 'restore', 'finish']);
assert.equal(defaultLanguage, 2070);
hasSelection = true;
languageChanges = [];
editor.proofingLanguage(2057);
assert.deepEqual(languageChanges, [2057]);
assert.equal(defaultLanguage, 2070);
hasSelection = false;
locked = true;
languageChanges = [];
assert.throws(() => editor.proofingLanguage(2057), /protected/);
assert.deepEqual(languageChanges, ['begin', 'select body', 'restore', 'finish']);
assert.equal(defaultLanguage, 2070);
editor.setWordWatermark('Draft');
assert.deepEqual(JSON.parse(editor.wordWatermark()), {text: 'Draft', present: true});
editor.setWordWatermark('');
assert.deepEqual(JSON.parse(editor.wordWatermark()), {text: '', present: false});

selection = [{get_ObjectType: () => 'image', get_ObjectValue: () => ({get_ImageUrl: () => 'photo.png'})}];
editor.restorePictureSize();
assert.equal(dimensions.Width, 150);
assert.equal(dimensions.Height, 100);

selection = [{get_ObjectType: () => 'link', get_ObjectValue: () => ({
    get_Value: () => '', get_InternalHyperlink: () => ({GetAnchor: () => '_heading'})
})}];
assert.deepEqual(JSON.parse(editor.openWordLink()), {page: 2, x: 14, y: 42});
assert.equal(bookmarked, '_heading');
console.log('Word tools check proofing language scope, watermarks, original image dimensions and heading bookmarks.');
