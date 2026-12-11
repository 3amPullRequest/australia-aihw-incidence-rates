// Use one age-band lookup for the AIHW labels and the population table.
let
    // Use 19 age bands and two more entries for unreported and withheld ages.
    Numbers = {1..21},
    // Build each entry from its position in the shared lookup.
    Band = (i as number) as record =>
        let
            // The first two bands cover infants and ages 1 to 4. The remaining regular bands start at multiples of five.
            Low = if i = 1 then 0 else if i = 2 then 1 else (i - 2) * 5,
            // Regular bands span five ages. The open-ended band has its own label below.
            High = if i = 1 then 0 else if i = 2 then 4 else Low + 4,
            // The leading zero lets single-digit ages sort correctly as text in Excel.
            Pad = (n as number) as text => Text.PadStart(Text.From(n), 2, "0"),
            // Match the wording AIHW uses in the two cubes so ReadCube can look up the band number.
            Source = if i = 1 then "Age under 1" else if i = 19 then "Age 85+ yrs" else if i = 20 then "Age not reported"
                     else "Age " & Text.From(Low) & "-" & Text.From(High) & " yrs",
            // Use shorter labels in the dashboard and keep Unreported separate from Withheld.
            Label = if i = 1 then "00 (under 1)" else if i = 19 then "85+" else if i = 20 then "Unreported"
                    else if i = 21 then "Withheld" else Pad(Low) & "-" & Pad(High)
        in
            // Withheld is the only source category without a numeric prefix.
            [Index = i, Source = if i = 21 then "n.p." else Pad(i) & "- " & Source, Label = Label]
in
    // Each row supplies the number, source text and dashboard label for one band.
    Table.FromRecords(List.Transform(Numbers, Band))
