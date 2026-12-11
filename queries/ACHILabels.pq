let
    Content = DataFolder(""){[Name = "achi_labels.xlsx"]}[Content],
    Book = Excel.Workbook(Content, null, true),
    Mapping = Book{[Item = "ACHILabels", Kind = "Table"]}[Data],
    Columns = Table.SelectColumns(Mapping, {"ACHI code", "Description"}),
    Clean = Table.Buffer(Table.TransformColumns(Columns, {
        {"ACHI code", each if _ is text and Text.Trim(_) <> "" then Text.Trim(_) else error "Missing ACHI code in achi_labels.xlsx.", type text},
        {"Description", each if _ is text and Text.Trim(_) <> "" then Text.Trim(_) else error "Missing description in achi_labels.xlsx.", type text}
    }))
in
    // A code can have only one dashboard label.
    Record.FromList(Clean[Description], Clean[ACHI code])
