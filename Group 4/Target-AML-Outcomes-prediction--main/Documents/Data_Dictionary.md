## Data Dictionary

The analysis uses the `aml_model_table` table from the TARGET-AML dataset. The table contains 1,882 children. Of these, 1,817 have a known two-year outcome; 65 were censored before day 730 and have unknown two-year status.

### Clinical and Demographic Variables

| Variable | Description | Type / Coding |
|---|---|---|
| `patient_id` | Patient identifier used to distinguish records and check for duplicates. | Identifier; excluded from predictors |
| `age_days` | Age at diagnosis, in days. | Numeric |
| `age_years` | Age at diagnosis converted from days using `age_days / 365.25`. | Derived numeric variable |
| `gender` | Patient gender as recorded in the source data. | Categorical |
| `race` | Race as recorded in the source data. | Categorical; may include unknown or missing values |
| `race_group` | Race category recoded for analysis; smaller or unmapped categories are grouped as `Other`. | Derived categorical variable |
| `ethnicity` | Ethnicity as recorded in the source data. | Categorical; may include unknown or missing values |
| `clinical_trial` | Clinical trial or protocol associated with the patient. | Categorical |
| `wbc_10e3_per_ul` | White blood cell count at diagnosis, in thousands of cells per microliter. | Numeric |
| `marrow_blast_pct` | Bone marrow blast percentage. | Numeric, percentage |
| `pb_blast_pct` | Peripheral blood blast percentage. | Numeric, percentage |
| `cns_disease` | Indicator for central nervous system disease. | Source-coded; missing values indicate unavailable information |

### Genetic Variables

For the binary marker fields, `1` indicates the marker is recorded as present and `0` indicates it is recorded as absent. Missing values represent unknown or unavailable status; they should not automatically be treated as negative.

| Variable | Description | Type / Coding |
|---|---|---|
| `flt3_itd` | FLT3 internal tandem duplication status. | Binary: `1` positive, `0` negative, missing unknown |
| `npm1_mutation` | NPM1 mutation status. | Binary: `1` positive, `0` negative, missing unknown |
| `cebpa_mutation` | CEBPA mutation status. | Binary: `1` positive, `0` negative, missing unknown |
| `t8_21` | t(8;21) status. | Binary: `1` positive, `0` negative, missing unknown |
| `inv16` | inv(16) status. | Binary: `1` positive, `0` negative, missing unknown |

### Outcome and Follow-Up Variables

| Variable | Description | Type / Coding |
|---|---|---|
| `event_730` | Whether the first recorded event occurred on or before day 730. | `1` = event by day 730; `0` = followed through day 730 without an event; missing = censored before day 730 |
| `outcome` | Readable label derived from `event_730` for tables and figures. | `Event by day 730` or `No event by day 730` |
| `efs_time_days` | Follow-up time in days used for event-free survival analyses. | Numeric; interpretation depends on event/censoring status |
| `efs_event` | Event indicator used with follow-up time. | Source-coded event/censoring indicator; confirm exact coding against the data definition |
| `first_event` | First recorded event information used to derive or validate the outcome. | Source field; confirm exact values against the data definition |

### Cohort and Data-Provenance Variables

| Variable | Description | Type / Coding |
|---|---|---|
| `in_model_cohort` | Indicates whether the record has a known two-year outcome and is included in the primary binary-outcome cohort. | `1` = included; `0` = not in the primary cohort |
| `exclusion_reason` | Reason a record is not included in the primary analysis, when applicable. | Text/category |
| `source_files` | Source-file information used to assemble the record. | Provenance field; not a predictor |
| `marrow_blast_source` | Source or provenance information for the marrow blast value. | Provenance field; not a predictor |
| `pb_blast_source` | Source or provenance information for the peripheral blood blast value. | Provenance field; not a predictor |

**Outcome note:** A first event includes relapse, induction failure, death, death without remission, or a second malignant neoplasm. Patients censored before day 730 have unknown two-year status and are excluded from the primary binary-outcome analysis rather than classified as event-free.
