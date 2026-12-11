// Read one full-year AIHW file. Both cubes use the same age, sex and stay categories.
(content as binary, midpointYear as number, optional principalDiagnosis as logical) as table =>
let
    // The procedure query omits the switch. The diagnosis query passes true.
    Diagnosis = principalDiagnosis = true,
    // Each cube identifies its coding edition with a different phrase.
    Classification = if Diagnosis then "ICD-10-AM Edition " else "ACHI Edition ",
    // Delay typing until the expected headers and count columns are known.
    Book = Excel.Workbook(content, null, true),
    // Restrict the search to worksheets. Excel may also expose tables and named ranges.
    Sheets = Table.SelectRows(Book, each [Kind] = "Sheet"),
    // Ignore case in tab names. Require exactly one sheet from the allowed names.
    Sheet = (names as list) as table => Table.SingleRow(Table.SelectRows(Sheets, each List.Contains(names, Text.Lower([Item]))))[Data],
    Period = Text.From(midpointYear - 1) & "-" & Text.End(Text.From(midpointYear), 2),
    // The edition and recorded period appear together near the top of Explanatory Notes.
    Title = List.Single(List.Select(List.FirstN(Sheet({"explanatory notes"})[Column1], 8),
        each _ is text and Text.Contains(_, Classification))),
    // Check the year printed inside the file. Keep the edition to help explain changes in codes over time.
    Edition = if Text.EndsWith(Text.Trim(Title), Period) then Text.BetweenDelimiters(Title, Classification, ",")
              else error ("The period inside the AIHW workbook does not match " & Period),
    // Select the detail tab for the full year. The diagnosis half-year tabs cover activity already in that total.
    Raw = Sheet(if Diagnosis then {"5-character pdx counts data","pdx counts data july-june"} else {"procedure counts data"}),
    // Retain every published level so a count can roll up to its known chapter or other parent.
    Descriptions = if Diagnosis then {"Diagnosis chapter","Diagnosis subchapter","3 digit diagnosis","4 digit diagnosis","5 digit diagnosis"}
                   else {"Procedure chapter","Procedure sub-chapter","Procedure block","Procedure code"},
    // The chapter heading marks the start of the detail table and should appear in the first 20 rows.
    Offset = List.PositionOf(List.FirstN(Raw[Column1], 20), Descriptions{0}),
    // Skip the preamble and use the AIHW headings as column names.
    Header = if Offset < 0 then error ("Missing annual data header in " & Period) else Table.PromoteHeaders(Table.Skip(Raw, Offset)),
    // Newer diagnosis files add the period to two headers. Use the same names for both layouts.
    AnnualColumns = if Diagnosis then Table.RenameColumns(Header, {{"Separations July - June","Separations"},{"Patient Days July - June","Patient Days"}}, MissingField.Ignore) else Header,
    // Separations drive the diagnosis rate. Patient days let the model calculate average stay.
    Counts = if Diagnosis then {"Separations","Patient Days"} else {"Procedures"},
    // Keep the fields the model needs. A missing required column signals a layout change.
    Fields = Table.SelectColumns(AnnualColumns, Descriptions & {"Age Group","Sex","Same-day Flag"} & Counts),
    // Use the same age-band numbers as Population, including the unreported and withheld categories.
    AgeIndex = Record.FromList(AgeBands[Index], AgeBands[Source]),
    // Map both historical labels for other or unreported sex to 3. Reserve 4 for withheld sex.
    SexIndex = [#"1- Male"=1, #"2- Female"=2, #"3- Not reported"=3, #"3- Other/Not reported"=3, #"n.p."=4],
    // Match the stay labels in AdmissionStay so the same filter can apply to both cubes.
    Stays = [#"1- Sameday"="Same day", #"2- Overnight"="Overnight", #"n.p."="Withheld"],
    Classified = Table.AddColumn(Fields, "Cohort key", each midpointYear * 1000 + Record.Field(AgeIndex, [Age Group]) * 10 + Record.Field(SexIndex, [Sex]), Int64.Type),
    // Keep each published count. Mark its withheld fields and leave their details unallocated.
    Clean = Table.TransformColumns(Classified, List.Transform(Descriptions, (col) => {col, each
        if _ = "n.p." then "Withheld" else if _ is text and Text.Trim(_) <> "" then Text.Trim(_)
        else error ("Missing " & col & " in " & Period), type text}) & {
        // Apply the shared stay labels and accept only whole numbers of zero or more for counts and days.
        {"Same-day Flag", each Record.Field(Stays, _), type text}} & List.Transform(Counts, (col) => {col,
        each if _ is number and _ >= 0 and _ = Number.RoundDown(_) then _
             else error ("Missing or invalid " & col & " in " & Period & ". Check the AIHW source before using this release."), Int64.Type})),
    // Use the column names expected by the Excel model and its measures.
    Named = Table.RenameColumns(Clean, {{"Same-day Flag","Stay"}} & (if Diagnosis then
        {{"Separations","Recorded separations"},{"Patient Days","Recorded days"}}
        else {{"Procedure chapter","Chapter"},{"Procedure sub-chapter","Subchapter"},{"Procedure block","Block"},
              {"Procedure code","Procedure"},{"Procedures","Recorded count"}})),
    // For a diagnosis with no finer subdivision, show the most detailed description that exists.
    // A field marked Withheld keeps that label.
    Label = if Diagnosis then Table.AddColumn(Named, "Diagnosis", each
        if Text.Contains([5 digit diagnosis], "no 5-character resolution", Comparer.OrdinalIgnoreCase) then
            (if Text.Contains([4 digit diagnosis], "no 4-character resolution", Comparer.OrdinalIgnoreCase) then [3 digit diagnosis] else [4 digit diagnosis])
        else [5 digit diagnosis], type text) else Named,
    // AIHW puts the identifier before the description. The code filter uses that identifier across editions.
    Code = if Diagnosis then Table.AddColumn(Label, "ICD code", each Text.BeforeDelimiter([Diagnosis] & " ", " "), type text)
           else Table.AddColumn(Label, "ACHI code", each Text.BeforeDelimiter([Procedure] & " ", " "), type text),
    // Keep the source edition available to anyone checking whether a code changed meaning.
    WithEdition = Table.AddColumn(Code, if Diagnosis then "ICD edition" else "ACHI edition", each Edition, type text),
    WithYear = Table.AddColumn(WithEdition, "Midpoint year", each midpointYear, Int64.Type)
in
    // The model gets age and sex from Population through the cohort key.
    Table.RemoveColumns(WithYear, {"Age Group","Sex"})
