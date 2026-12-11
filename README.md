# `australia-aihw-incidence-rates`

Open **dashboard.xlsx** in desktop Excel for Windows. You can filter the saved PivotTables using the embedded Data Model. [Open the workbook](dashboard.xlsx)

## Use the dashboard

| Sheet            | What it shows                                                                                          |
| ---------------- | ------------------------------------------------------------------------------------------------------ |
| Guide            | How to use the PivotTables and interpret the counts, rates and gaps.                                   |
| Sheet 1          | Estimated procedure counts by ACHI code and description. Use the Year filter to select calendar years. |
| Sheet 2          | Estimated hospital separations by Year. Filter by ICD code, age band, sex or stay.                     |
| Procedure Trend  | Estimated procedure counts by Year for the selected ACHI code.                                         |
| Separation Trend | Estimated separations by Year for the selected ICD code.                                               |

Use the drop-downs above each PivotTable or the **Year** drop-down in the table header. Expand **+** beside **All** to browse a report filter. Select **All** or **Clear Filter** to reset it. On each trend sheet, the filter above the PivotTable updates the scatter chart and its linear best fit. Clear the code filter to see the total.

Right-click a PivotTable and select **Show Field List** to change the layout. On **Sheet 1**, **Procedure** contains the ACHI code and its dashboard description. **Source procedure** gives the label as published. Use **Chapter** or **Block** to group procedures. On **Sheet 2**, use **Diagnosis chapter** or a more detailed field from **Diagnoses**. Take **Year**, **Age band** and **Sex** from **Population** and **Stay** from **AdmissionStay**.

Add **procedures_rate** or **principal_diagnosis_rate** to Values for estimated events per resident-year. **Resident exposure** uses the June population for the selected years, ages and sexes. **Person-years** and **Diagnosis exposure** also check that the selected event series has estimates for every selected year. **Published procedures**, **Diagnosis separations**, **Patient days** and **Mean stay days** use the original July–June records. [Definitions and worked checks](ASSUMPTIONS.md)

## Update the data

1. Download the annual **Procedures data cube** Excel workbook, check its recorded period in **Explanatory Notes**, and save it in `data/procedures_cube/` as `procedures_cube_YYYY-YY.xlsx`. [AIHW procedure downloads](https://www.aihw.gov.au/reports/hospitals/procedures-data-cubes/contents/summary)
2. Download the annual **Separation statistics by principal diagnosis** Excel workbook for the desired year. Keep the workbook intact, including its annual tab. Save it in `data/principal_diagnosis_cube/` as `principal_diagnosis_cube_YYYY-YY.xlsx`. For example, a 2025–26 release would use `principal_diagnosis_cube_2025-26.xlsx`. Keep one file per year in each folder. Add a new year or replace a revised release with the same name. Either series can be updated first. [AIHW principal diagnosis downloads](https://www.aihw.gov.au/reports/hospitals/principal-diagnosis-data-cubes/contents/summary)
3. Under **Data downloads → Time series spreadsheets**, choose **Population – Australia** (Table 59). Replace `data/population/population_data.xlsx` with that workbook. For a 2026 rate, the workbook needs June 2026 population estimates. [ABS population downloads](https://www.abs.gov.au/statistics/people/population/national-state-and-territory-population/latest-release#data-downloads)
4. When a new release changes the wording of an ACHI code, review or add its row in the **ACHI labels** table in **achi_labels.xlsx**. Enter the code and preferred description in their own columns. The **Observed labels** sheet lists the wording changes found in the supplied releases. Save and close the source files.
5. In **dashboard.xlsx**, choose **Data → Refresh All**. To check the source totals, clear the code, age, sex and stay filters and add **Published procedures** or **Diagnosis separations** as appropriate. Compare the year ending in June with **Grand Total** on the source summary. On **Sheet 1**, move **Procedure** to Filters and **Year** to Rows to see national totals by year. For newer diagnosis files, use **PDx Counts Summary July-June**. Verify **Resident exposure** has a value for the new year if you use rates. Save the workbook.

To share or move the project, keep `dashboard.xlsx`, `achi_labels.xlsx` and the `data/` folder together. If you share a ZIP, extract it before opening the workbook. Power Query finds the inputs from the saved workbook's location.

For refresh errors, inspect **Data → Queries & Connections**, the filenames, each cube's explanatory title and the ABS table title. A changed layout or invalid count needs review. Excel can retain the previous successful result after a failed refresh.

## Query maintenance

M lives in `queries/`. The PQTest runner uses the checkout's `data/`. In Excel, the `DataFolder` query reads the `DashboardWorkbookLocation` named cell on **Guide**. Use `tools/sync.py push` to sync edited queries to Excel. The workbook's DAX measures and relationships can be maintained with `tools/pricing_model.py` after Population, AdmissionStay, Procedures and Diagnoses have been loaded to the Data Model. [Repository tooling](AGENTS.md)
