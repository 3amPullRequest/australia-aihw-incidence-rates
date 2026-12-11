let
    FileYears = CubeFiles[Midpoint year] & DiagnosisFiles[Midpoint year],
    Years = {List.Min(FileYears)..List.Max(FileYears)},
    Ages = List.Buffer(AgeBands[Label]),
    Sexes = {"Male", "Female", "Other / unreported", "Withheld"},
    CohortKey = (year as number, band as number, sex as number) as number => year * 1000 + band * 10 + sex,
    Snapshots = Table.Buffer(Table.AddColumn(PopulationSnapshots, "Key", each Text.From(CohortKey([Year], [Band], [Sex])), type text)),
    JunePopulation = Record.FromList(Snapshots[People], Snapshots[Key]),
    Cohort = (year as number, band as number, sex as number) as record =>
        let
            Key = CohortKey(year, band, sex),
            Eligible = band <= 19 and sex <= 2,
            Exposure = Record.FieldOrDefault(JunePopulation, Text.From(Key)),
            Missing = if Eligible and (Exposure = null or Exposure <= 0) then 1 else 0
        in
            [#"Cohort key" = Key, Year = year, #"Age band" = Ages{band-1}, Sex = Sexes{sex-1},
             #"Annual exposure" = Exposure, #"Missing ERP" = Missing],
    Records = List.Combine(List.Transform(Years, (year) =>
        List.Combine(List.Transform({1..21}, (band) => List.Transform({1..4}, (sex) => Cohort(year, band, sex))))))
in
    Table.TransformColumnTypes(Table.FromRecords(Records), {{"Cohort key", Int64.Type}, {"Year", Int64.Type},
        {"Age band", type text}, {"Sex", type text}, {"Annual exposure", type number}, {"Missing ERP", Int64.Type}})
