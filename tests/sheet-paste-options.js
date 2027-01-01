(function () {
    function cell(column, row) {
        eoEngine.selectCells(column, row, column, row);
        return JSON.parse(eoEngine.getState()).sheet.text;
    }

    cell(0, 0);
    eoEngine.setCellText("3");
    cell(1, 0);
    eoEngine.setCellText("=A1*2");
    eoEngine.selectCells(0, 0, 1, 0);
    var copied = JSON.parse(eoEngine.copy());
    if (!copied.internal)
        throw new Error("The range could not be copied.");

    cell(3, 3);
    eoEngine.pasteWorksheet("values", copied.text, copied.internal);
    if (cell(3, 3) !== "3" || cell(4, 3) !== "6")
        throw new Error("Values-only paste did not retain the calculated result.");

    cell(3, 5);
    eoEngine.pasteWorksheet("formulas", copied.text, copied.internal);
    if (cell(4, 5) !== "=D6*2")
        throw new Error("Formulas-only paste lost the relative reference.");

    cell(3, 7);
    eoEngine.pasteWorksheet("transpose", copied.text, copied.internal);
    if (cell(3, 7) !== "3" || !cell(3, 8) || cell(4, 7))
        throw new Error("Transpose did not change the pasted range from columns to rows.");

    return "Folio worksheet paste options checked";
})();
