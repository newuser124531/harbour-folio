(function () {
    var fields = JSON.parse(eoEngine.pdfFields());
    var name = fields.find(function (field) { return field.name === "Review name"; });
    var checkbox = fields.find(function (field) { return field.name === "Review confirmed"; });
    if (!name || name.page !== 0 || !name.editable || !checkbox || checkbox.page !== 1
        || !checkbox.editable || !checkbox.required)
        throw new Error("An authored field did not reopen on the expected page.");
    return "Folio reopened editable fields";
})();
