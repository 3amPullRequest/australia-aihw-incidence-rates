"""Install the dashboard relationships and DAX measures after the four model tables load."""
from sync import get_workbook


RESIDENT_EXPOSURE = """
VAR AgeGroups = VALUES(Population[Age band])
VAR SexGroups = VALUES(Population[Sex])
VAR UnknownAge = CONTAINS(AgeGroups, Population[Age band], "Withheld")
    || CONTAINS(AgeGroups, Population[Age band], "Unreported")
VAR UnknownSex = CONTAINS(SexGroups, Population[Sex], "Withheld")
    || CONTAINS(SexGroups, Population[Sex], "Other / unreported")
RETURN IF((COUNTROWS(AgeGroups) < 21 && UnknownAge)
    || (COUNTROWS(SexGroups) < 4 && UnknownSex) || SUM(Population[Missing ERP]) > 0,
    BLANK(), SUM(Population[Annual exposure]))
""".strip()


def covered_exposure(count_measure):
    return f"""IF(COUNTROWS(FILTER(VALUES(Population[Year]),
        ISBLANK([{count_measure}]))) > 0, BLANK(), [Resident exposure])"""


def install(wb, *, save=True):
    model = wb.Model
    tables = {t.Name: t for t in model.ModelTables}
    existing = {(r.ForeignKeyTable.Name, r.ForeignKeyColumn.Name,
                 r.PrimaryKeyTable.Name, r.PrimaryKeyColumn.Name) for r in model.ModelRelationships}
    for fact in ("Procedures", "Diagnoses"):
        for dimension, key in (("Population", "Cohort key"), ("AdmissionStay", "Stay")):
            if (fact, key, dimension, key) not in existing:
                model.ModelRelationships.Add(tables[fact].ModelTableColumns.Item(key),
                                             tables[dimension].ModelTableColumns.Item(key))

    measures = {m.Name: m for m in model.ModelMeasures}
    # Upgrade the original procedure-only dashboard without breaking its PivotTables.
    if "Per resident" in measures and "procedures_rate" not in measures:
        measure = measures.pop("Per resident")
        measure.Name = "procedures_rate"
        measures[measure.Name] = measure

    def set_measure(name, table, expression, precision, description):
        if name in measures:
            if measures[name].Formula.strip().lstrip("=") != expression.strip():
                measures[name].Formula = expression
            if measures[name].Description != description:
                measures[name].Description = description
            return
        if precision == "%":
            fmt = model.ModelFormatPercentageNumber
            fmt.DecimalPlaces = 2
        elif precision == 0:
            fmt = model.ModelFormatWholeNumber
            fmt.UseThousandSeparator = True
        else:
            fmt = model.ModelFormatDecimalNumber
            fmt.DecimalPlaces = precision
            fmt.UseThousandSeparator = True
        measures[name] = model.ModelMeasures.Add(name, tables[table], expression, fmt, description)

    set_measure("Resident exposure", "Population", RESIDENT_EXPOSURE, 1, "June population for the selected years, ages and sexes.")
    specs = [
        ("Procedures", "Published procedures", "Recorded count", "Estimated procedures", "Person-years", "procedures_rate",
         "ACHI code", "Code withheld", "Withheld share", "Procedures per 1,000", "Procedure age index"),
        ("Diagnoses", "Diagnosis separations", "Recorded separations", "Estimated separations", "Diagnosis exposure", "principal_diagnosis_rate",
         "ICD code", "Diagnosis code withheld", "Diagnosis withheld share", "Diagnoses per 1,000", "Diagnosis age index"),
    ]
    for table, count, column, estimate, exposure, rate, code, masked, share, per_thousand, index in specs:
        set_measure(count, table, f"SUM({table}[{column}])", 0, "Published July–June events. Year identifies the June at the end of the period.")
        set_measure(estimate, table, f"SUM({table}[Estimated count])", 1, "Calendar midyear event estimate, calculated separately for each code.")
        set_measure(exposure, table, covered_exposure(estimate), 1, "Resident-years where the selected event estimates have coverage.")
        set_measure(rate, table, f"DIVIDE([{estimate}], [{exposure}])", 8, "Estimated events per resident-year.")
        set_measure(per_thousand, table, f"[{rate}] * 1000", 3, "Estimated events per 1,000 resident-years.")
        set_measure(index, table, f"DIVIDE([{rate}], CALCULATE([{rate}], ALL(Population[Age band])))", 3,
                    "Age-specific frequency divided by the all-age frequency at the remaining filters.")
        set_measure(masked, table, f'CALCULATE([{count}], KEEPFILTERS({table}[{code}] = "Withheld"))', 0,
                    "Published events with the most detailed code withheld.")
        set_measure(share, table, f"DIVIDE([{masked}], [{count}])", "%", "Share of published events with withheld code.")
    set_measure("Per 100,000", "Procedures", "[procedures_rate] * 100000", 3, "Procedures per 100,000 resident-years.")
    set_measure("Patient days", "Diagnoses", "SUM(Diagnoses[Recorded days])", 0, "Published July–June patient days. Year identifies the June at the end of the period.")
    set_measure("Mean stay days", "Diagnoses", "DIVIDE([Patient days], [Diagnosis separations])", 2,
                "Published patient days per published separation in the selected diagnosis mix.")
    if save:
        wb.Save()
    print(f"Installed {len(measures)} measures and {model.ModelRelationships.Count} relationships.", flush=True)


if __name__ == "__main__":
    install(get_workbook())
