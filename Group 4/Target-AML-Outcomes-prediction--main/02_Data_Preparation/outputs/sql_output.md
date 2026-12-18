# Results of the SQL data preparation script

Output of `sql/TARGET_AML_model_table_analysis.sql`, run on the course MariaDB server
(phpMyAdmin, database `I501_Fall2026_rshirad_group04_db`) on 28 November 2026 (final version).
Only summary counts are shown here

## Cohort flow

| Step | Records |
|---|---|
| Rows in the five clinical spreadsheets | 2,698 |
| Distinct patient IDs | 2,144 |
| IDs with clinical data (30 empty rows removed), one row per ID | 2,114 |
| Unique children (22 TARGET-21 copies of TARGET-20 children removed) | 2,092 |
| Without APL (73 removed: 71 in trial AAML0631 + 2 FAB M3 in AAML0531) | 2,019 |
| **Under 18 = `aml_model_table`** (137 aged 18 or over removed) | **1,882** |
| of which two-year outcome known (`in_model_cohort` = 1) | 1,817 |
| of which censored before day 730 (`in_model_cohort` = 0, kept in the table) | 65 |

## Part A: Explore the raw data

**1a. Rows and patients per file** (one row per patient in every file)

| File | Rows | Patients |
|---|---|---|
| Discovery | 465 | 465 |
| Validation | 626 | 626 |
| LowDepth | 449 | 449 |
| AAML1031 | 1,069 | 1,069 |
| Additional | 89 | 89 |

**1c. All five files together:** 2,698 rows, 2,144 unique IDs, 30 empty rows
(an ID but no clinical data: 12 in Validation, 18 in Discovery).

**3b. Patients shared between files**

| File A | File B | Shared patients |
|---|---|---|
| LowDepth | Validation | 363 |
| Discovery | Validation | 111 |
| Discovery | LowDepth | 110 |
| AAML1031 | Discovery | 4 |
| AAML1031 | Validation | 4 |
| AAML1031 | LowDepth | 2 |
| Additional | Discovery | 1 |

**4a. Patients whose files disagree**

| Field | Patients with a conflict |
|---|---|
| first_event | 3 |
| efs_days | 168 |
| npm1 | 7 |
| sex | 0 |
| age_days | 0 |
| trial | 0 |

The 3 first-event conflicts (TARGET-20-PAPXVK, -PARHKY, -PATDVM) are resolved by taking the
newest file first (LowDepth), which matches the GDC follow-up data (Step 6).

**4c. CNS disease reported "Yes"** (Not to be used as a predictor as it can introduce bias)

| File | Patients | CNS "Yes" | % |
|---|---|---|---|
| LowDepth | 449 | 32 | 7.1 |
| Validation | 614 | 41 | 6.7 |
| Discovery | 447 | 30 | 6.7 |
| AAML1031 | 1,069 | 1,023 | 95.7 |
| Additional | 89 | 34 | 38.2 |

## Part B: Refine the data

**Step 5. Merge:** 2,114 rows after merge = 2,114 unique IDs.

**Step 6. Validation against GDC:** 2,114 patients compared with the GDC `follow_up` file;
first event agrees for 2,114 (100%) and event-free survival days agree for 2,114 (100%).

**Step 7. Duplicate children:** 22 six-letter patient codes appear as both TARGET-20 and
TARGET-21 with the same first event and follow-up. Result: 2,092 unique children,
22 duplicate records.

| Trial | Children |
|---|---|
| AAML03P1 | 100 |
| AAML0531 | 776 |
| AAML0631 (APL) | 71 |
| AAML1031 | 1,078 |
| CCG2961 | 67 |
| **Total** | **2,092** |

## Part C: Model table checks

**C1. Records per exclusion step** (view `v_model_all`, all 2,114 records)

| Step | Records |
|---|---|
| Included (`aml_model_table`) | 1,882 |
| Age 18 or over | 137 |
| APL (AAML0631 or FAB M3) | 73 |
| Duplicate record (TARGET-21 copy) | 22 |
| **Total** | **2,114** |

**C2. Rows and outcomes by trial**

| Trial | Children | Event by day 730 | No event by day 730 | Censored before day 730 | `in_model_cohort` = 1 | Event rate | Event at any time |
|---|---|---|---|---|---|---|---|
| AAML03P1 | 96 | 46 | 47 | 3 | 93 | 49.5% | 51 |
| AAML0531 | 729 | 341 | 372 | 16 | 713 | 47.8% | 372 |
| AAML1031 | 991 | 507 | 438 | 46 | 945 | 53.7% | 536 |
| CCG2961 | 66 | 50 | 16 | 0 | 66 | 75.8% | 52 |
| **Total** | **1,882** | **944** | **873** | **65** | **1,817** | **52.0%** | **1,011** |

**C3. Every event within 730 days is kept** (no record is removed for short follow-up)

| Step | Records with an event by day 730 |
|---|---|
| Included | 944 |
| Age 18 or over | 63 |
| Duplicate record (TARGET-21 copy) | 18 |
| APL (AAML0631 or FAB M3) | 8 |

**C4. Missing values in `aml_model_table` (1,882 children)**

| Variable | Missing |
|---|---|
| Age, gender | 0 |
| Race (Unknown) | 161 |
| Ethnicity (Unknown) | 65 |
| WBC | 3 |
| Marrow blast % | 131 |
| Peripheral blood blast % | 26 |
| FLT3-ITD | 2 |
| NPM1 | 14 |
| CEBPA | 10 |
| t(8;21) | 61 |
| inv(16) | 60 |

**C5. Age rounding:** TARGET-20-PANDIX is 6,573 days old (17.996 years, shown as 18.00).
It is under 18, so age is filtered on `age_days`, not the rounded `age_years`.

**C6. Columns:** patient_id, clinical_trial, age_days, age_years, gender, race, ethnicity,
wbc_10e3_per_ul, marrow_blast_pct, pb_blast_pct, cns_disease, flt3_itd, npm1_mutation,
cebpa_mutation, t8_21, inv16, efs_time_days, first_event, efs_event, source_files,
marrow_blast_source, pb_blast_source, event_730, exclusion_reason, in_model_cohort.

(1,905 records = these 1,882 + 21 TARGET-21 duplicates + 2 FAB M3 children), and outcome,
follow-up, age, sex, WBC, blast percentages and genetic markers agree.
