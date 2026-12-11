// Turn ABS Table 59 into one June population estimate per year, age band and sex.
let
    // The fixed filename lets a new ABS release replace the existing population history.
    Book = Excel.Workbook(DataFolder("population"){[Name = "population_data.xlsx"]}[Content], null, true),
    // Check geography in the index before using the data sheets.
    Index = Book{[Item="Index", Kind="Sheet"]}[Data],
    // The national table title should appear near the top of the second column.
    IsAustralia = List.AnyTrue(List.Transform(List.RemoveNulls(List.FirstN(Index[Column2], 12)),
        each Text.Contains(Text.From(_), "Estimated Resident Population By Single Year Of Age, Australia", Comparer.OrdinalIgnoreCase))),
    // ABS can split the age series across worksheets whose names begin with Data.
    Sheets = if IsAustralia then Table.SelectRows(Book, each [Kind] = "Sheet" and Text.StartsWith([Item], "Data"))
             else error "Expected the ABS national single-year-of-age workbook (Table 59, Australia).",
    // Convert one wide sheet into a table with one row per sex, age and June observation.
    Read = (raw as table) as table =>
        let
            // The first row holds the series labels for each population column.
            Header = Table.PromoteHeaders(raw, [PromoteAllScalars=true]),
            // ABS puts the observation period in the first column.
            DateColumn = Table.ColumnNames(Header){0},
            // Keep the male and female series. Their sum already supplies the all-sex population.
            Series = List.Select(Table.ColumnNames(Header), each
                // ABS separates the measure, sex and age in each header with semicolons.
                let Parts = List.Transform(Text.Split(_, ";"), Text.Trim)
                in List.Count(Parts) >= 3 and Parts{0} = "Estimated Resident Population" and List.Contains({"Male","Female"}, Parts{1})),
            // Use one name for the observation column across the data sheets.
            WithDate = Table.RenameColumns(Table.SelectColumns(Header, {DateColumn} & Series), {{DateColumn, "Month"}}),
            // Skip the metadata rows. Excel can supply dates as date values or serial numbers.
            Dates = Table.SelectRows(WithDate, each [Month] is date or [Month] is datetime or [Month] is number),
            // Keep null cells through the unpivot so incomplete June snapshots can be identified.
            Filled = Table.ReplaceValue(Dates, null, "Missing", Replacer.ReplaceValue, Series),
            // Move the series columns into rows so the query can group counts by age band and sex.
            Long = Table.UnpivotOtherColumns(Filled, {"Month"}, "Series", "Value"),
            // Recover the year, age and sex for the population groups.
            Rows = Table.AddColumn(Long, "Classification", each
                let
                    Fields = List.Transform(Text.Split([Series], ";"), Text.Trim),
                    // Use 100 as a label for the open-ended 100-and-over series.
                    Age = if Fields{2} = "100 and over" then 100 else Number.FromText(Fields{2}, "en-AU"),
                    // Match the AIHW age bands in AgeBands, including everyone aged 85 and over.
                    Band = if Age = 0 then 1 else if Age < 5 then 2 else if Age >= 85 then 19 else Number.IntegerDivide(Age,5) + 2,
                    // Convert Excel's period value to a date before reading the month and year.
                    Month = Date.From([Month])
                in
                    // A different age range or month would change the basis of the denominator.
                    if Age < 0 or Age > 100 or Number.RoundDown(Age) <> Age or Date.Month(Month) <> 6 then
                        error "Expected ABS ages 0 to 100+ and annual June dates."
                    else [Year=Date.Year(Month), Age=Age, Band=Band, Sex=if Fields{1} = "Male" then 1 else 2]),
            // Expose the grouping columns so the band total can check each age.
            Expanded = Table.ExpandRecordColumn(Rows, "Classification", {"Year","Age","Band","Sex"}),
            // Use the same columns even when a sheet contains only the Persons series.
            OutputColumns = {"Year","Age","Band","Sex","Value"}
        in if List.IsEmpty(Series) then #table(OutputColumns,{}) else Table.SelectColumns(Expanded, OutputColumns),
    // Combine the age series across the workbook before checking each band for gaps.
    Rows = Table.Combine(List.Transform(Sheets[Data], Read)),
    // Sum single ages only when the full band is available for the June observation.
    Grouped = Table.Group(Rows, {"Year","Band","Sex"}, {{"People", (t) =>
        let
            // Every row in this group has the same band, so the first row identifies it.
            Band = t[Band]{0},
            // The oldest band needs ages 85 through 99 plus the 100-and-over series.
            Expected = if Band = 1 then 1 else if Band = 2 then 4 else if Band = 19 then 16 else 5,
            // Check ages and population values separately before adding them.
            Ages = t[Age],
            Values = t[Value]
        in
            // A duplicate age could inflate the population. A gap or invalid count leaves this June estimate missing.
            if List.Count(List.Distinct(Ages)) <> List.Count(Ages) then error "Duplicate ABS series or duplicate June observation."
            else if List.Count(Ages) <> Expected or not List.AllTrue(List.Transform(Values, each _ is number and _ >= 0 and Number.RoundDown(_) = _)) then null
            else List.Sum(Values), type nullable number}})
in
    // A workbook with no matching June observations cannot supply any rates.
    if Table.IsEmpty(Grouped) then error "No national male/female June observations found in the ABS Data sheets." else Grouped
