# How to interpret the hospital rates

**Sheet 1** counts hospital procedures by financial year. **Sheet 2** counts completed episodes of admitted care by principal diagnosis and financial year. The workbook also offers rate measures that use the Australian resident population to estimate exposure. The supplied files cover July 2015 through June 2025. [Open the workbook](dashboard.xlsx)

| Workbook measure | What counts as one event | Unit |
| --- | --- | --- |
| `procedures_rate` | One recorded occurrence of the selected procedure | Procedures per resident-year |
| `principal_diagnosis_rate` | One completed episode of admitted care with the selected principal diagnosis | Separations per resident-year |

Hospitals call the end of an episode of admitted care a *separation*. Each episode has one principal diagnosis. A single episode can include several procedures. A person who returns to hospital can contribute several separations in a year. Estimating the chance of a first diagnosis would require records that follow individuals over time. [AIHW principal diagnosis user guide](https://www.aihw.gov.au/reports/hospitals/principal-diagnosis-data-cubes/contents/user-guide)

## Reproduce the national rates for 2024–25

One resident contributes one resident-year of exposure over a full year. The Australian Bureau of Statistics (ABS) estimates how many people live in Australia at 30 June. **We assume population changes linearly between observations.** The average population for July 2024 through June 2025 therefore lies halfway between the two June estimates. [ABS population series and scope](https://www.abs.gov.au/statistics/people/population/national-state-and-territory-population/latest-release)

| Step | Calculation from the supplied files | Result |
| --- | --- | ---: |
| Average the populations at 30 June 2024 and 30 June 2025 | (27,194,286 + 27,601,739) ÷ 2 | 27,398,012.5 resident-years |
| Divide published procedures by exposure | 28,105,605 ÷ 27,398,012.5 | 1.025826 procedures per resident-year |
| Divide published separations by exposure | 12,776,704 ÷ 27,398,012.5 | 0.466337 separations per resident-year |

Add **Procedures per 1,000** to Values on **Sheet 1** or **Diagnoses per 1,000** on **Sheet 2** to show the corresponding rate per 1,000 resident-years. For 2024–25 the rates are 1,025.826 procedures and 466.337 separations per 1,000 resident-years. Repeat procedures make a figure above 1,000 possible.

## What changes when you filter a PivotTable?

| Selection | Effect on events | Effect on resident exposure |
| --- | --- | --- |
| Financial year, age band or sex | Restricts both event counts to the selected group | Uses that group’s population for the selected years |
| Same day or overnight | Counts only episodes with that stay type and procedures recorded during them | Keeps the population for the selected years, ages and sexes |
| Procedure code or diagnosis code | Each code filters its own event series | Keeps the same resident population |

When changing the layout of either PivotTable, take year, age and sex from **Population**. Take **Stay** from **AdmissionStay**. Filters apply to the selected PivotTable. To measure a procedure’s frequency among women, select Female as well as the procedure code.

The Australian Institute of Health and Welfare (AIHW) publishes the procedure and diagnosis counts in separate files. You can compare two selected codes side by side. To find how often a procedure occurs *during an admission for a particular diagnosis*, you would need counts linking both codes to the same episode.

### A principal diagnosis example on Sheet 2

Filter to 2024–25, Female, ages 65–69, Overnight and ICD code J18.9 (pneumonia, unspecified). Add **Patient days**, **Mean stay days**, **Diagnosis exposure** or **Diagnoses per 1,000** to Values to check the figures. The source records 2,072 separations with that principal diagnosis and 10,216 patient days. The average population of women aged 65–69 was 714,091.

| Question | Calculation | Interpretation |
| --- | --- | --- |
| How frequent were these overnight episodes? | 2,072 ÷ 714,091 × 1,000 | 2.902 separations per 1,000 resident-years among women aged 65–69 |
| How long did each episode last on average? | 10,216 ÷ 2,072 | 4.93 patient days per separation |

For a procedure check on **Sheet 1**, filter to ACHI code 40803-00 (intracranial stereotactic localisation), Male, 00 (under 1) and Overnight for the same year. AIHW recorded 17 procedures against 149,301 resident-years of exposure. Add **Per 100,000** to Values to see the rate of 11.386 procedures per 100,000 resident-years. All measures use full precision before rounding for display.

## How the workbook estimates and pools exposure

**Age and sex.** ABS Table 59 gives a population for each age and sex. The workbook groups these into under 1, 1–4, five-year bands from 5–9 to 80–84, and 85+. The oldest band includes the ABS estimate for everyone aged 100 or older. Adding the male and female populations gives the all-sexes exposure. The ABS *Persons* series provides an independent check.

**Gaps in population data.** A June estimate needs a valid count for every age in the selected band and sex. If any age is missing, the workbook finds the nearest complete June estimates before and after the gap. It fills the gap in proportion to the number of days elapsed. The same calculation applies if the entire June observation is missing.

If either endpoint falls outside the available population history, the workbook leaves that group’s rate blank. It also leaves a combined rate blank if any required group has missing or zero exposure.

**Several years or groups.** The pooled rate equals total events divided by total resident-years. Each selected age and sex group contributes exposure once per year. This gives larger populations more weight. The workbook treats each financial year as one year, including a leap year.

**Different release years.** The Data Model includes a year as soon as either AIHW file arrives. The count PivotTable shows years with published counts for its selection. **Resident exposure** can show a population even when one event file is missing. Each rate requires a published count for its selection in every selected year. If only the procedure file has arrived, the new procedure rate can appear. A diagnosis rate pooled across that year stays blank.

In the field list, *Resident exposure* gives the common population. *Person-years* and *Diagnosis exposure* apply the published-count check for procedures and diagnoses respectively.

## How to read withheld counts, blanks and zeros

AIHW sometimes publishes a numeric event count but marks its code, age, sex or stay as `n.p.` for confidentiality. The workbook labels that field **Withheld**. It keeps the events and any published patient days in every total the known details support. It leaves the withheld detail unallocated.

In 2024–25, the national procedure total included 960,645 events with a withheld code. The diagnosis total included 179,935 separations with the most detailed code withheld. To see these counts and shares, leave the code filter at **(All)**. Add **Code withheld** and **Withheld share** to Values on **Sheet 1**, or **Diagnosis code withheld** and **Diagnosis withheld share** on **Sheet 2**. A named code can understate activity because its count includes only events AIHW could assign to it. [AIHW procedures data cubes](https://www.aihw.gov.au/reports/hospitals/procedures-data-cubes/contents/summary)

| What you see | How to interpret it |
| --- | --- |
| An event count of zero | The source explicitly published zero. With valid exposure, the rate is zero. |
| A blank event count | No published row matches the selection. The event frequency is unknown. |
| An event count beside a blank rate | Check population coverage, unmatched age or sex categories, and the years selected. A count can remain available without a usable denominator. |
| A refresh error about a count | A source row has a missing or invalid number. Refresh stops so you can check that release. |

AIHW also uses *Unreported* for age and *Other / unreported* for sex. The workbook keeps these distinct from *Withheld*. An event with known age and unknown sex can still contribute to its age band when all sexes are selected.

ABS provides populations for males and females. A partial selection such as Female plus Withheld has no matching population, so its rate stays blank. Selecting **all** sexes pairs all recorded events with the full resident population. The same rule applies to age.

## Comparing years and applying rates to a portfolio

**Read the age index against its own baseline.** To see rates by age, move **Age band** from Filters to Rows. Add **Procedure age index** on **Sheet 1** or **Diagnosis age index** on **Sheet 2** to Values. The index divides each age band’s rate by the all-age rate with the same year, sex, stay and code filters. An index of 1.25 means 25% more events per resident-year than the all-age benchmark. The all-age count includes events with unknown age when the remaining filters allow them. Check the event count before using an index from a small group.

**Check the code edition before interpreting a trend.** AIHW uses the Australian Classification of Health Interventions (ACHI) for procedures. It uses the Australian modification of the international disease classification (ICD-10-AM) for diagnoses. The supplied years span editions 9 to 12. A code or its meaning can change between editions. The workbook follows the literal code across releases. A filter on the full description also depends on its wording. Use the edition fields to investigate a break in a trend. [AIHW procedures user guide](https://www.aihw.gov.au/reports/hospitals/procedures-data-cubes/contents/user-guide)

**Match the portfolio to the exposure.** AIHW counts admitted care in public and private hospitals across all states and territories. The collection excludes boarders, newborns with only unqualified care days, and posthumous organ procurement. The resident population approximates the population these hospitals serve. The rates make no adjustment for visitors, residents treated overseas or clinical eligibility. [AIHW collection scope](https://www.aihw.gov.au/reports/hospitals/principal-diagnosis-data-cubes/contents/technical-notes)

Differences in age or sex mix can change the overall rate. To allow for mix, apply each group’s event rate to its covered member-years and sum the expected episodes or procedures.

For example, suppose a portfolio has 10,000 covered member-years among women aged 65–69. Applying the overnight J18.9 rate above gives about 29 expected episodes (10,000 × 2,072 ÷ 714,091). This assumes comparable hospital use within that group. To estimate claim cost, allow for benefit eligibility and the amount payable per covered event.

## How to trace a figure to its source

- **Procedures.** Each annual file contributes its *Procedure Counts Data* sheet once. Compare the result with *Grand Total* on the annual summary. The release’s *Explanatory Notes* give its scope and exceptions. For example, the 2024–25 notes say Tasmania supplied gender in place of sex. [AIHW technical notes](https://www.aihw.gov.au/reports/hospitals/procedures-data-cubes/contents/technical-notes)
- **Principal diagnoses.** Through 2021–22, use *5-character PDx counts Data*. From 2022–23, use *PDx Counts Data July-June*. The two half-year tabs cover the same activity and can withhold different details. Use the full-year summary to check totals. For 2024–25 it reports 12,776,704 separations and 34,344,990 patient days. [AIHW principal diagnosis data cubes](https://www.aihw.gov.au/reports/hospitals/principal-diagnosis-data-cubes/contents/summary)
- **Diagnosis detail.** The workbook retains the chapter, subchapter and three-, four- and five-character source fields. When a diagnosis has no five-character subdivision, it displays the applicable four- or three-character description. *ICD code* takes the identifier from that description. If AIHW withholds the detailed code, the broader category remains usable wherever AIHW published it.
- **Source revisions.** The filename year must match the year in the cube’s explanatory title. A refresh uses the files currently in the data folders. Replacing an AIHW release or the ABS population history can therefore change earlier rates. [Download and refresh instructions](README.md)
