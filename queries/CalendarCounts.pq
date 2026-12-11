// Convert counts at the AIHW period midpoints into calendar midyear estimates.
(releaseTables as list, codeColumn as text, countColumn as text, firstYear as number, lastYear as number) as table =>
let
    // Work out which releases contain each code before reading the detailed counts.
    CodeYears = Table.Combine(List.Transform(releaseTables, each
        Table.Distinct(Table.SelectColumns(_, {codeColumn, "Midpoint year"})))),
    WeightsForCode = (codeRows as table) as table =>
        let
            Observations = List.Buffer(List.Sort(List.Distinct(codeRows[Midpoint year]))),
            // Each calendar midpoint sits halfway between two January anchors.
            WeightsForYear = (year as number) as list =>
                let
                    Before = List.Last(List.Select(Observations, each _ <= year), null),
                    After = List.First(List.Select(Observations, each _ > year), null),
                    LaterWeight = if Before = null or After = null then null else (year + 0.5 - Before) / (After - Before)
                in
                    if Before = null then {{After, year, 1}}
                    else if After = null then {{Before, year, 1}}
                    else {{Before, year, 1 - LaterWeight}, {After, year, LaterWeight}},
            Weights = #table({"Anchor", "Year", "Weight"},
                List.Combine(List.Transform({firstYear..lastYear}, WeightsForYear)))
        in
            Weights,
    // All rows for a code share the same anchors, including each age, sex and stay.
    Grouped = Table.Group(CodeYears, {codeColumn}, {{"Weights", WeightsForCode, type table}}),
    WeightKey = Table.RenameColumns(Grouped, {{codeColumn, "Weight code"}}),
    Weights = Table.ExpandTableColumn(WeightKey, "Weights", {"Anchor", "Year", "Weight"}),
    Joined = Table.Join(Table.Combine(releaseTables), {codeColumn, "Midpoint year"},
        Weights, {"Weight code", "Anchor"}, JoinKind.Inner, JoinAlgorithm.RightHash),
    Estimated = Table.AddColumn(Joined, "Estimated count", each Record.Field(_, countColumn) * [Weight], type number),
    // Attach the original counts and patient days only to the year of their source midpoint.
    SourceColumns = if countColumn = "Recorded separations" then {countColumn, "Recorded days"} else {countColumn},
    Flagged = List.Accumulate(SourceColumns, Estimated, (state, column) =>
        Table.AddColumn(state, "Published " & column, each
            if [Midpoint year] = [Year] then Record.Field(_, column) else null, Int64.Type)),
    Cohorts = Table.AddColumn(Flagged, "Calendar cohort", each [Year] * 1000 + Number.Mod([Cohort key], 1000), Int64.Type),
    Clean = Table.RemoveColumns(Cohorts, SourceColumns & {"Cohort key", "Midpoint year", "Weight code", "Anchor", "Year", "Weight"})
in
    Table.RenameColumns(Clean, {{"Calendar cohort", "Cohort key"}} &
        List.Transform(SourceColumns, each {"Published " & _, _}))
