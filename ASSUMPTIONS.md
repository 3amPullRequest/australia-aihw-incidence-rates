Z

# How to interpret the hospital rates

The dashboard measures how often Australian hospitals record a procedure or finish an episode of care for a particular diagnosis. Both rates use Australian residents as the population at risk. Start on **Pricing overview** to see the event counts, population exposure and rates together.

| Workbook measure             | What counts as one event                                                     | Unit                          |
| ---------------------------- | ---------------------------------------------------------------------------- | ----------------------------- |
| `procedures_rate`          | One recorded occurrence of the selected procedure                            | Procedures per resident-year  |
| `principal_diagnosis_rate` | One completed episode of admitted care with the selected principal diagnosis | Separations per resident-year |

Hospitals call the end of an episode of admitted care a *separation*. Each episode has one principal diagnosis: the condition chiefly responsible for the admission. A single episode can include several procedures. A person who returns to hospital can contribute several separations in a year. [AIHW principal diagnosis user guide](https://www.aihw.gov.au/reports/hospitals/principal-diagnosis-data-cubes/contents/user-guide)

## Reproduce the national rates for 2024–25

**One resident-year is one person’s worth of exposure for one year.** The Australian Bureau of Statistics (ABS) estimates how many people live in Australia at 30 June. We assume population changes linearly between observations. Under that assumption, the average population for July 2024 through June 2025 is halfway between the two June estimates. [ABS population series and scope](https://www.abs.gov.au/statistics/people/population/national-state-and-territory-population/latest-release)

| Step                                                     | Calculation from the supplied files |                                 Result |
| -------------------------------------------------------- | ----------------------------------- | -------------------------------------: |
| Average the populations at 30 June 2024 and 30 June 2025 | (27,194,286 + 27,601,739) ÷ 2      |            27,398,012.5 resident-years |
| Divide published procedures by exposure                  | 28,105,605 ÷ 27,398,012.5          |  1.025826 procedures per resident-year |
| Divide published separations by exposure                 | 12,776,704 ÷ 27,398,012.5          | 0.466337 separations per resident-year |

The overview cards multiply these rates by 1,000. They show **1,025.826 procedures** and **466.337 separations** per 1,000 resident-years. The procedure rate can exceed 1,000 because one resident can have several procedures. Estimating a person’s chance of a first diagnosis would require records that follow that person over time.

## What changes when you filter a PivotTable?

| Selection                        | Effect on events                                                             | Effect on resident exposure                                 |
| -------------------------------- | ---------------------------------------------------------------------------- | ----------------------------------------------------------- |
| Financial year, age band or sex  | Restricts both event counts to the selected group                            | Uses that group’s population for the selected years        |
| Same day or overnight            | Counts only episodes with that stay type and procedures recorded during them | Keeps the population for the selected years, ages and sexes |
| Procedure code or diagnosis code | Each code filters its own event series                                       | Keeps the same resident population                          |

For a custom PivotTable, use **Population** for year, age and sex. Use **AdmissionStay → Stay** to filter both series. For a procedure rate among women, select Female. Choosing a procedure specific to women still leaves all residents in the denominator until you select a sex.

The Australian Institute of Health and Welfare (AIHW) publishes the procedure and diagnosis counts in separate files. You can compare two selected codes side by side. To find how often a procedure occurs *during an admission for a particular diagnosis*, you would need counts linking both codes to the same episode.

### A pricing example from Diagnosis explorer

Select 2024–25, Female, ages 65–69, Overnight and diagnosis J18.9 (pneumonia, unspecified). The source records 2,072 separations with that principal diagnosis and 10,216 patient days. The average population of women aged 65–69 was 714,091. Each of the following answers a different pricing question.

| Question                                    | Calculation               | Interpretation                                                     |
| ------------------------------------------- | ------------------------- | ------------------------------------------------------------------ |
| How frequent were these overnight episodes? | 2,072 ÷ 714,091 × 1,000 | 2.902 separations per 1,000 resident-years among women aged 65–69 |
| How long did each episode last on average?  | 10,216 ÷ 2,072           | 4.93 patient days per separation                                   |

Procedure explorer works the same way. In 2024–25, AIHW recorded 17 overnight occurrences of procedure 40803-00 among boys under one. Their exposure was 149,301 resident-years. The procedure measure **Per 100,000** therefore gives 11.386. The workbook rounds rates for display after it calculates them.

## How the workbook estimates and pools exposure

**Age and sex.** The workbook reads the male and female single-year-of-age estimates from ABS Table 59. It adds them into the AIHW age bands: under 1, 1–4, five-year bands from 5–9 to 80–84, and 85+. The last band includes everyone aged 100 or older. The male and female estimates together give the all-sexes exposure. The separate ABS *Persons* series provides an independent check on the national total.

**Gaps in population data.** A June estimate needs a valid count for every age in that age band and sex. If a June estimate is missing or incomplete, the workbook looks for complete observations on either side. It estimates the missing population according to the share of days elapsed between them. If either side is missing, the affected rate stays blank. A missing or non-positive exposure for a required group also makes the combined rate blank.

**Several years or groups.** The workbook adds events across the selection, adds the corresponding resident-years once, then divides the two sums. A larger population therefore carries more weight. Each financial year contributes one year of exposure, including a leap year. Adding another procedure code changes the count without counting the same population twice.

**Different release years.** A year appears if either AIHW series has a file for it. *Resident exposure* shows the common population when available. *Person-years* applies a further check for procedures, and *Diagnosis exposure* applies it for diagnoses. Each requires a published count for that selection in every selected year. For example, if only the procedure file has arrived for a new year, its procedure rate can appear. A diagnosis rate pooled across that year stays blank, even if earlier years have counts.

## How to read withheld counts, blanks and zeros

AIHW sometimes publishes a numeric event count but marks its code, age, sex or stay as `n.p.` for confidentiality. The workbook labels that field **Withheld**. It keeps the events and any published patient days in every total the known details support. It leaves the withheld detail unallocated.

In 2024–25, the national procedure total already included 960,645 events with a withheld code. The diagnosis total included 179,935 separations with the most detailed code withheld. Selecting a named code counts only events AIHW assigned to it. Adding the withheld events to the national total would count them twice. **Coverage** shows the withheld-code count and share for each series and year. [AIHW procedures data cubes](https://www.aihw.gov.au/reports/hospitals/procedures-data-cubes/contents/summary)

| What you see                       | How to interpret it                                                                                                                            |
| ---------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------- |
| An event count of zero             | The source explicitly published zero. With valid exposure, the rate is zero.                                                                   |
| A blank event count                | No published row matches the selection. The event frequency is unknown.                                                                        |
| An event count beside a blank rate | Check population coverage, unmatched age or sex categories, and the years selected. A count can remain available without a usable denominator. |
| A refresh error about a count      | A source row has a missing or invalid number. Refresh stops for review. The workbook does not estimate a value for that row.                   |

AIHW also uses *Unreported* for age and *Other / unreported* for sex. The workbook keeps these distinct from *Withheld*. An event with known age and unknown sex can still contribute to its age band when all sexes are selected.

ABS provides no separate population for an unknown age or sex. Selecting Female together with Withheld, for example, leaves the rate blank. Selecting **all** sexes uses the full male-plus-female population and includes events with unknown sex. The same rule applies to age. A rate for a named group can therefore understate its frequency when AIHW could not assign some events to that group.

## Comparing years and applying rates to a portfolio

**Read the age index against its own baseline.** On **Age profile**, the index divides an age band’s rate by the all-age rate. The year, sex, stay and code filters stay the same. An index of 1.25 means 25% more events per resident-year than the all-age benchmark. The all-age count includes events with unknown age when the remaining filters allow them. Check the underlying event count before relying on a relativity from a small group.

**Check the code edition before interpreting a trend.** AIHW uses the Australian Classification of Health Interventions (ACHI) for procedures. It uses the Australian modification of the international disease classification (ICD-10-AM) for diagnoses. The supplied years span editions 9 to 12. A code or its meaning can change between editions. The workbook follows the literal code across releases. A filter on the full description also depends on its wording. Use the edition fields to investigate a break in a trend. [AIHW procedures user guide](https://www.aihw.gov.au/reports/hospitals/procedures-data-cubes/contents/user-guide)

**Match the portfolio to the exposure.** These are national rates for admitted activity in public and private hospitals. They use the resident population as a proxy for the people those hospitals serve. They include repeat use and make no adjustment for visitors, residents treated overseas or clinical eligibility. Differences in age or sex mix alone can change the overall rate.

For a portfolio estimate, apply each relevant group’s frequency to its covered member-years and sum the expected events. That calculation assumes comparable utilisation and benefit eligibility within each group. Moving from expected events to expected claim cost also requires the benefit payable per event. Mean stay measures hospital use in days.

## How to trace a figure to its source

- **Procedures.** Each annual file contributes its *Procedure Counts Data* sheet once. Compare the result with *Grand Total* on the annual summary. The release’s *Explanatory Notes* give its scope and exceptions. For example, the 2024–25 notes say Tasmania supplied gender in place of sex. [AIHW technical notes](https://www.aihw.gov.au/reports/hospitals/procedures-data-cubes/contents/technical-notes)
- **Principal diagnoses.** Through 2021–22, use *5-character PDx counts Data*. From 2022–23, use *PDx Counts Data July-June*. The two half-year tabs cover the same activity and can withhold different details. Use the full-year summary to check totals. For 2024–25 it reports 12,776,704 separations and 34,344,990 patient days. [AIHW principal diagnosis data cubes](https://www.aihw.gov.au/reports/hospitals/principal-diagnosis-data-cubes/contents/summary)
- **Diagnosis detail.** The workbook retains the chapter, subchapter and three-, four- and five-character source fields. When a diagnosis has no five-character subdivision, it displays the applicable four- or three-character description. *ICD code* takes the identifier from that description. If AIHW withholds the detailed code, the broader category remains usable wherever AIHW published it.
- **Source revisions.** The filename year must match the year in the cube’s explanatory title. A refresh uses the files currently in the data folders. Replacing an AIHW release or the ABS population history can therefore change earlier rates. [Download and refresh instructions](README.md)
