let
    Years = DiagnosisFiles[Midpoint year],
    Tables = Table.AddColumn(DiagnosisFiles, "Rows", each ReadCube([Content], [Midpoint year], true)),
    Estimates = CalendarCounts(Tables[Rows], "ICD code", "Recorded separations", List.Min(Years), List.Max(Years))
in
    // Keep codes as text. Use whole numbers for the population key, separations and patient days.
    Table.TransformColumnTypes(Estimates, {{"Diagnosis chapter", type text},{"Diagnosis subchapter", type text},
        {"3 digit diagnosis", type text},{"4 digit diagnosis", type text},{"5 digit diagnosis", type text},
        {"Diagnosis", type text},{"ICD code", type text},{"ICD edition", type text},{"Stay", type text},
        {"Cohort key", Int64.Type},{"Recorded separations", Int64.Type},{"Recorded days", Int64.Type},
        {"Estimated count", type number}})
