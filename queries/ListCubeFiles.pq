// Find the annual workbooks for one AIHW series.
(folder as text) as table =>
let
    // Read the immediate series folder. Subfolders can hold archived copies outside the import.
    Files = DataFolder(folder),
    // The series prefix keeps lock files and unrelated spreadsheets out of the import.
    Cubes = Table.SelectRows(Files, each Text.StartsWith([Name], folder & "_") and Text.Lower([Extension]) = ".xlsx"),
    // The January midpoint of a July–June period falls in its closing year.
    WithYear = Table.AddColumn(Cubes, "Midpoint year", each
        let
            // Read the recorded period from the filename.
            Label = Text.BetweenDelimiters([Name], folder & "_", ".", 0, 0),
            // Send malformed years to the filename check below.
            Year = try Number.FromText(Text.Start(Label, 4), "en-AU") otherwise null,
            // The ending year must be the next calendar year.
            Expected = if Year = null then "" else Text.From(Year) & "-" & Text.End(Text.From(Year + 1), 2)
        in
            // Require a full match so backup copies or an incorrect ending year cannot add events.
            if Year <> null and Year >= 1900 and [Name] = folder & "_" & Expected & ".xlsx" then Year + 1
            else error ("Expected " & folder & "_YYYY-YY.xlsx, found " & [Name]), Int64.Type),
    // Keep the year and file content for import, plus the filename for inspection.
    Selected = Table.SelectColumns(WithYear, {"Midpoint year", "Name", "Content"})
in
    // Each series needs at least one release. Return the available files in year order.
    if Table.IsEmpty(Selected) then error ("No annual workbooks found in data\" & folder)
    else Table.Sort(Selected, {{"Midpoint year", Order.Ascending}})
