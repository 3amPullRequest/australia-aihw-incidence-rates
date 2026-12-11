let
    Years = CubeFiles[Midpoint year],
    Tables = Table.AddColumn(CubeFiles, "Rows", each ReadCube([Content], [Midpoint year])),
    Estimates = CalendarCounts(Tables[Rows], "ACHI code", "Recorded count", List.Min(Years), List.Max(Years)),
    Sources = Table.RenameColumns(Estimates, {{"Procedure", "Source procedure"}}),
    Labels = ACHILabels,
    Labeled = Table.AddColumn(Sources, "Procedure", each
        let Description = Record.FieldOrDefault(Labels, [ACHI code])
        in if Description = null then [Source procedure] else [ACHI code] & " " & Description, type text)
in
    // Give Excel text fields for filters and whole numbers for the population key and procedure count.
    Table.TransformColumnTypes(Labeled, {{"Chapter", type text}, {"Subchapter", type text}, {"Block", type text},
        {"Procedure", type text}, {"Source procedure", type text}, {"ACHI code", type text}, {"ACHI edition", type text},
        {"Stay", type text}, {"Cohort key", Int64.Type}, {"Recorded count", Int64.Type}, {"Estimated count", type number}})
