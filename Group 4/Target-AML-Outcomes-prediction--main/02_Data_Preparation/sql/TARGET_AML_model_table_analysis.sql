/* =============================================================================
   TARGET-AML: from raw clinical spreadsheets to the model table
   -----------------------------------------------------------------------------
   Project : Predicting a first event within 2 years (730 days) of diagnosis
             in pediatric AML.
             Model 1 = age, sex, race, ethnicity
             Model 2 = Model 1 + FLT3-ITD, NPM1, CEBPA, t(8;21), inv(16)
   Database: I501_Fall2026_rshirad_group04_db (MariaDB 10.11, phpMyAdmin)
   Author  : Shivani Goel

   What this script shows
   ----------------------
   This is the full analysis trail, in the order it was done:
     PART A  Explore the raw data   (Steps 1-4: counts, overlaps, conflicts)
     PART B  Refine the data        (Steps 5-7: merge, validate, de-duplicate)
     PART C  Build the model table  (Step 8: exclusions, model table, checks)

   Result in one line
   ------------------
   2,698 rows -> 2,144 IDs -> 2,114 with data -> 2,092 unique children
   -> 2,019 without APL (AAML0631 or FAB M3) -> 1,882 under 18 = aml_model_table

   Three extra columns hold the two-year outcome: event_730, exclusion_reason,
   in_model_cohort. Children censored before day 730 (65) are KEPT in the table:
     1,817  in_model_cohort = 1  two-year outcome known (944 events, 873 without)
        65  in_model_cohort = 0  censored before day 730 (event_730 is NULL)
   * Nothing in the raw tables is changed. Only Step 8 creates a new table
     (aml_model_table)
   * Source tables (one per spreadsheet, imported from CSV):
       target_aml_lowdepth    TARGET_AML_ClinicalData_LowDepthRNAseq_20230720
       target_aml_validation  TARGET_AML_ClinicalData_Validation_20230720
       target_aml_discovery   TARGET_AML_ClinicalData_Discovery_20230720
       target_aml_aaml1031    TARGET_AML_ClinicalData_AML1031_20230720
       target_aml_additional  TARGET_AML_ClinicalData_AAML1031_AAML0631_additionalCases
     plus the GDC files clinical (clinical.tsv) and follow_up (follow_up.tsv),
     used only to validate (Step 6).
   ============================================================================= */

/* =============================================================================
   STEP 0  Check the tables and column names
   ============================================================================= */

SHOW TABLES;
DESCRIBE target_aml_lowdepth;  

/* #############################################################################
   PART A  EXPLORE THE RAW DATA
   ############################################################################# */

/* =============================================================================
   STEP 1  Count rows and patients in each file
   Question: does each file have one row per patient?
   ============================================================================= */

-- 1a. Rows vs. distinct patient IDs in each file
SELECT 'Discovery'  AS source, COUNT(*) AS n_rows, COUNT(DISTINCT target_usi) AS n_patients FROM target_aml_discovery
UNION ALL SELECT 'Validation', COUNT(*), COUNT(DISTINCT target_usi) FROM target_aml_validation
UNION ALL SELECT 'LowDepth',   COUNT(*), COUNT(DISTINCT target_usi) FROM target_aml_lowdepth
UNION ALL SELECT 'AAML1031',   COUNT(*), COUNT(DISTINCT target_usi) FROM target_aml_aaml1031
UNION ALL SELECT 'Additional', COUNT(*), COUNT(DISTINCT target_usi) FROM target_aml_additional;
-- Result: n_rows = n_patients in every file (465, 626, 449, 1,069, 89; 2,698 in total).
-- Meaning: WITHIN a file each patient appears once. Across files, we check next. 


-- 1b. Stack the five files into one view.
--     source   = which spreadsheet the row came from
--     priority = which file wins when files disagree (used in Step 5):
--                1 LowDepth (newest export, longest follow-up), 2 Validation,
--                3 Discovery, 4 AAML1031, 5 Additional
CREATE OR REPLACE VIEW v_clin_all AS
SELECT 'LowDepth' AS source, 1 AS priority, t.* FROM (
  SELECT target_usi                                AS usi,
         gender                                    AS gender,
         race                                      AS race,
         ethnicity                                 AS ethnicity,
         age_at_diagnosis_in_days                  AS age_days,
         protocol                                  AS trial,
         first_event                               AS first_event,
         event_free_survival_time_in_days          AS efs_days,
         wbc_at_diagnosis                          AS wbc,
         bone_marrow_leukemic_blast_percentage AS marrow_blast_pct,
         peripheral_blasts                         AS pb_blast_pct,
         fab_category                              AS fab_category,
         cns_disease                               AS cns_disease,
         flt3_itd_positive                        AS flt3_itd,
         npm_mutation                              AS npm1,
         cebpa_mutation                            AS cebpa,
         t_8_21                                   AS t_8_21,
         inv_16                                   AS inv_16
  FROM target_aml_lowdepth) t
UNION ALL
SELECT 'Validation', 2, t.* FROM (
  SELECT target_usi, gender, race, ethnicity, age_at_diagnosis_in_days, protocol,
         first_event, event_free_survival_time_in_days, wbc_at_diagnosis,
         bone_marrow_leukemic_blast_percentage, peripheral_blasts, fab_category, cns_disease, flt3_itd_positive,
         npm_mutation, cebpa_mutation, t_8_21, inv_16
  FROM target_aml_validation) t
UNION ALL
SELECT 'Discovery', 3, t.* FROM (
  SELECT target_usi, gender, race, ethnicity, age_at_diagnosis_in_days, protocol,
         first_event, event_free_survival_time_in_days, wbc_at_diagnosis,
         bone_marrow_leukemic_blast_percentage, peripheral_blasts, fab_category, cns_disease, flt3_itd_positive,
         npm_mutation, cebpa_mutation, t_8_21, inv_16
  FROM target_aml_discovery) t
UNION ALL
SELECT 'AAML1031', 4, t.* FROM (
  SELECT target_usi, gender, race, ethnicity, age_at_diagnosis_in_days, protocol,
         first_event, event_free_survival_time_in_days, wbc_at_diagnosis,
         bone_marrow_leukemic_blast_percentage, peripheral_blasts, fab_category, cns_disease, flt3_itd_positive,
         npm_mutation, cebpa_mutation, t_8_21, inv_16
  FROM target_aml_aaml1031) t
UNION ALL
SELECT 'Additional', 5, t.* FROM (
  SELECT target_usi, gender, race, ethnicity, age_at_diagnosis_in_days, protocol,
         first_event, event_free_survival_time_in_days, wbc_at_diagnosis,
         bone_marrow_leukemic_blast_percentage, peripheral_blasts, fab_category, cns_disease, flt3_itd_positive,
         npm_mutation, cebpa_mutation, t_8_21, inv_16
  FROM target_aml_additional) t;


-- 1c. Rows, unique IDs and empty rows across all five files
SELECT COUNT(*)                   AS total_rows,
       COUNT(DISTINCT TRIM(usi))  AS unique_ids,
       SUM(NULLIF(TRIM(gender), '') IS NULL
           AND NULLIF(TRIM(first_event), '') IS NULL) AS blank_rows
FROM v_clin_all;
-- Result: total_rows = 2,698, unique_ids = 2,144, blank_rows = 30.
-- Meaning: 2,698 - 2,144 = 554 rows belong to patients already counted in
--          another file, so the files OVERLAP and cannot simply be stacked.


-- 1d. Look at the 30 empty rows (an ID but no clinical data)
SELECT source, usi
FROM v_clin_all
WHERE NULLIF(TRIM(gender), '') IS NULL
  AND NULLIF(TRIM(first_event), '') IS NULL;
-- Result: 30 rows (18 in Discovery, 12 in Validation).
-- Decision: drop them in Step 2. 2,144 - 30 = 2,114 patient IDs with data.


-- 1e. Examples of patients that appear in more than one file
SELECT usi,
       COUNT(*) AS n_files,
       GROUP_CONCAT(source ORDER BY priority SEPARATOR ' + ') AS files
FROM v_clin_all
GROUP BY usi
HAVING COUNT(*) > 1
ORDER BY n_files DESC
LIMIT 10;
-- Result: some patients appear in up to 4 files (e.g. LowDepth + Validation + Discovery).


/* =============================================================================
   STEP 2  Clean and standardize the values
   Problems found in the raw files:
     * Capitalization differs ("Induction Failure" vs "Induction failure", "YES" vs "Yes")
     * Missing values come as blank, 'NA', 'N/A', 'Unknown', 'Not done', 'Not reported'.
       ('NA' appeared when the spreadsheets were saved as CSV.)
     * Everything was imported as text, so numbers must be converted.
   Coding of the genetic markers: 1 = Yes (positive), 0 = No (negative), NULL = unknown.
   ============================================================================= */

CREATE OR REPLACE VIEW v_clin_std AS
SELECT source,
       priority,
       TRIM(usi) AS usi,

       -- Trial (Protocol): any missing-value text -> NULL
       CASE WHEN LOWER(COALESCE(TRIM(trial), '')) IN ('', 'na', 'n/a', 'null', 'unknown', 'not reported')
            THEN NULL ELSE TRIM(trial) END AS trial,

       -- Numbers: cast only if the text is numeric, otherwise NULL
       CASE WHEN TRIM(age_days) REGEXP '^[0-9]+(\\.[0-9]+)?$'
            THEN CAST(TRIM(age_days) AS DECIMAL(10,0)) END AS age_days,

       -- Sex: standardize to 'Male' / 'Female'
       CASE WHEN LOWER(TRIM(gender)) IN ('male', 'female')
            THEN CONCAT(UPPER(LEFT(TRIM(gender), 1)), LOWER(SUBSTRING(TRIM(gender), 2))) END AS sex,

       -- Race and ethnicity: 'Unknown' / 'Not reported' / 'NA' / blank -> NULL
       CASE WHEN LOWER(COALESCE(TRIM(race), '')) IN ('', 'na', 'n/a', 'null', 'unknown', 'not reported')
            THEN NULL ELSE TRIM(race) END AS race,
       CASE WHEN LOWER(COALESCE(TRIM(ethnicity), '')) IN ('', 'na', 'n/a', 'null', 'unknown', 'not reported')
            THEN NULL ELSE TRIM(ethnicity) END AS ethnicity,

       CASE WHEN TRIM(wbc) REGEXP '^[0-9]+(\\.[0-9]+)?$'
            THEN CAST(TRIM(wbc) AS DECIMAL(10,1)) END AS wbc_10e3_per_ul,
       CASE WHEN TRIM(marrow_blast_pct) REGEXP '^[0-9]+(\\.[0-9]+)?$'
            THEN CAST(TRIM(marrow_blast_pct) AS DECIMAL(10,1)) END AS marrow_blast_pct,
       CASE WHEN TRIM(pb_blast_pct) REGEXP '^[0-9]+(\\.[0-9]+)?$'
            THEN CAST(TRIM(pb_blast_pct) AS DECIMAL(10,1)) END AS pb_blast_pct,

       -- FAB category (M0-M7); M3 = acute promyelocytic leukemia (APL)
       CASE WHEN LOWER(COALESCE(TRIM(fab_category), '')) IN ('', 'na', 'n/a', 'null', 'unknown', 'not reported', '.')
            THEN NULL ELSE UPPER(TRIM(fab_category)) END AS fab_category,

       -- Yes/No columns -> 1/0; 'Unknown', 'Not done', blank -> NULL
       CASE LOWER(TRIM(cns_disease)) WHEN 'yes' THEN 1 WHEN 'no' THEN 0 END AS cns_disease,
       CASE LOWER(TRIM(flt3_itd))    WHEN 'yes' THEN 1 WHEN 'no' THEN 0 END AS flt3_itd,
       CASE LOWER(TRIM(npm1))        WHEN 'yes' THEN 1 WHEN 'no' THEN 0 END AS npm1,
       CASE LOWER(TRIM(cebpa))       WHEN 'yes' THEN 1 WHEN 'no' THEN 0 END AS cebpa,
       CASE LOWER(TRIM(t_8_21))      WHEN 'yes' THEN 1 WHEN 'no' THEN 0 END AS t_8_21,
       CASE LOWER(TRIM(inv_16))      WHEN 'yes' THEN 1 WHEN 'no' THEN 0 END AS inv_16,

       -- Outcome: same capitalization everywhere ("Induction failure", "Censored", ...)
       CASE WHEN LOWER(COALESCE(TRIM(first_event), '')) IN ('', 'na', 'n/a', 'null')
            THEN NULL
            ELSE CONCAT(UPPER(LEFT(TRIM(first_event), 1)), LOWER(SUBSTRING(TRIM(first_event), 2))) END AS first_event,
       CASE WHEN TRIM(efs_days) REGEXP '^[0-9]+(\\.[0-9]+)?$'
            THEN CAST(TRIM(efs_days) AS DECIMAL(10,0)) END AS efs_days
FROM v_clin_all
-- Drop the 30 empty rows found in Step 1d
WHERE NOT (LOWER(COALESCE(TRIM(gender), ''))      IN ('', 'na', 'n/a', 'null')
       AND LOWER(COALESCE(TRIM(first_event), '')) IN ('', 'na', 'n/a', 'null'));

-- Check: rows per file after cleaning
SELECT source, COUNT(*) AS n_rows
FROM v_clin_std
GROUP BY source
ORDER BY MIN(priority);
-- Result: LowDepth 449, Validation 614, Discovery 447, AAML1031 1,069, Additional 89
--         (2,668 rows; the 30 empty rows are gone).


/* =============================================================================
   STEP 3  See how the files overlap
   Question: which files share patients?
   ============================================================================= */

-- 3a. Which combination of files each patient appears in
SELECT files, COUNT(*) AS patients
FROM (SELECT usi, GROUP_CONCAT(source ORDER BY priority SEPARATOR ' + ') AS files
      FROM v_clin_std
      GROUP BY usi) t
GROUP BY files
ORDER BY patients DESC;

-- 3b. How many patients each pair of files shares
SELECT a.source AS file_a, b.source AS file_b, COUNT(*) AS shared_patients
FROM v_clin_std a
JOIN v_clin_std b ON a.usi = b.usi AND a.source < b.source
GROUP BY a.source, b.source
ORDER BY shared_patients DESC;
-- Result: LowDepth + Validation 363, Discovery + Validation 111,
--         Discovery + LowDepth 110, AAML1031 with any other file: 10 or fewer.
-- Meaning: Discovery, Validation and LowDepth are different exports of largely the
--          same AAML0531 / AAML03P1 / CCG2961 patients. About 500 patients are in
--          2-4 files, so rows must be MERGED (Step 5), not stacked.


/* =============================================================================
   STEP 4  Find conflicting values, and the CNS problem
   Question: when a patient is in several files, do the files agree?
   ============================================================================= */

-- 4a. Number of patients whose files disagree, per field
SELECT 'first_event' AS field, COUNT(*) AS patients_with_conflict
FROM (SELECT usi FROM v_clin_std GROUP BY usi HAVING COUNT(DISTINCT first_event) > 1) x
UNION ALL SELECT 'efs_days', COUNT(*)
FROM (SELECT usi FROM v_clin_std GROUP BY usi HAVING COUNT(DISTINCT efs_days) > 1) x
UNION ALL SELECT 'npm1', COUNT(*)
FROM (SELECT usi FROM v_clin_std GROUP BY usi HAVING COUNT(DISTINCT npm1) > 1) x
UNION ALL SELECT 'sex', COUNT(*)
FROM (SELECT usi FROM v_clin_std GROUP BY usi HAVING COUNT(DISTINCT sex) > 1) x
UNION ALL SELECT 'age_days', COUNT(*)
FROM (SELECT usi FROM v_clin_std GROUP BY usi HAVING COUNT(DISTINCT age_days) > 1) x
UNION ALL SELECT 'trial', COUNT(*)
FROM (SELECT usi FROM v_clin_std GROUP BY usi HAVING COUNT(DISTINCT trial) > 1) x;
-- Result:
--   sex, age, trial : 0   (files agree)
--   efs_days        : 168 (all event-free patients; LowDepth has longer follow-up)
--   first_event     : 3   (older file says Censored, LowDepth records a later event)
--   npm1            : 7   (files disagree, no clear newer version)
-- Decision: trust the newest file first -> priority order in Step 5.

-- 4b. The 3 first-event conflicts in detail
SELECT usi, source, first_event, efs_days
FROM v_clin_std
WHERE usi IN (SELECT usi FROM v_clin_std GROUP BY usi HAVING COUNT(DISTINCT first_event) > 1)
ORDER BY usi, priority;
-- Result: TARGET-20-PAPXVK, TARGET-20-PARHKY, TARGET-20-PATDVM.
--         In each, LowDepth has the event (Relapse / Induction failure);
--         the older file still says Censored.


-- 4c. The CNS disease problem: % "Yes" in each file
--     CNS disease = leukemia already in the brain/spinal fluid AT DIAGNOSIS
--     (CDE: "Central Nervous System Disease At Diagnosis Present Indicator").
SELECT source,                                                     -- spreadsheet
       COUNT(*)                                        AS patients, -- patients in the file
       SUM(cns_disease = 1)                            AS cns_yes,  -- CNS disease = Yes
       ROUND(100 * SUM(cns_disease = 1) / COUNT(*), 1) AS pct_yes   -- as a percentage
FROM v_clin_std
GROUP BY source
ORDER BY MIN(priority);
-- Result: LowDepth 7.1%, Validation 6.7%, Discovery 6.7%, AAML1031 95.7%, Additional 38.2%.
-- Meaning: about 7% is realistic; 96% in AAML1031 is not. The column was coded
--          differently in that file.
-- Decision: do NOT use CNS disease as a predictor (it would mostly learn
--           "this child is from AAML1031"). It is kept in the table for reference only.


/* #############################################################################
   PART B  REFINE THE DATA
   ############################################################################# */

/* =============================================================================
   STEP 5  Merge to one row per patient ID
   Rule: for each field, take the value from the highest-priority file that has
   a known value (LowDepth > Validation > Discovery > AAML1031 > Additional).
   How: GROUP_CONCAT(... ORDER BY priority) lists the values in priority order and
        skips NULLs; SUBSTRING_INDEX(..., '|', 1) keeps the first one.
   The highest-priority file always has both first_event and efs_days, so the
   outcome pair always comes from the same file.
   ============================================================================= */

CREATE OR REPLACE VIEW v_patient_merged AS
SELECT usi,
  SUBSTRING_INDEX(GROUP_CONCAT(trial            ORDER BY priority SEPARATOR '|'), '|', 1) AS trial,
  SUBSTRING_INDEX(GROUP_CONCAT(age_days         ORDER BY priority SEPARATOR '|'), '|', 1) AS age_days,
  SUBSTRING_INDEX(GROUP_CONCAT(sex              ORDER BY priority SEPARATOR '|'), '|', 1) AS sex,
  SUBSTRING_INDEX(GROUP_CONCAT(race             ORDER BY priority SEPARATOR '|'), '|', 1) AS race,
  SUBSTRING_INDEX(GROUP_CONCAT(ethnicity        ORDER BY priority SEPARATOR '|'), '|', 1) AS ethnicity,
  SUBSTRING_INDEX(GROUP_CONCAT(wbc_10e3_per_ul  ORDER BY priority SEPARATOR '|'), '|', 1) AS wbc_10e3_per_ul,
  SUBSTRING_INDEX(GROUP_CONCAT(marrow_blast_pct ORDER BY priority SEPARATOR '|'), '|', 1) AS marrow_blast_pct,
  SUBSTRING_INDEX(GROUP_CONCAT(pb_blast_pct     ORDER BY priority SEPARATOR '|'), '|', 1) AS pb_blast_pct,
  SUBSTRING_INDEX(GROUP_CONCAT(fab_category     ORDER BY priority SEPARATOR '|'), '|', 1) AS fab_category,
  SUBSTRING_INDEX(GROUP_CONCAT(cns_disease      ORDER BY priority SEPARATOR '|'), '|', 1) AS cns_disease,
  SUBSTRING_INDEX(GROUP_CONCAT(flt3_itd         ORDER BY priority SEPARATOR '|'), '|', 1) AS flt3_itd,
  SUBSTRING_INDEX(GROUP_CONCAT(npm1             ORDER BY priority SEPARATOR '|'), '|', 1) AS npm1,
  SUBSTRING_INDEX(GROUP_CONCAT(cebpa            ORDER BY priority SEPARATOR '|'), '|', 1) AS cebpa,
  SUBSTRING_INDEX(GROUP_CONCAT(t_8_21           ORDER BY priority SEPARATOR '|'), '|', 1) AS t_8_21,
  SUBSTRING_INDEX(GROUP_CONCAT(inv_16           ORDER BY priority SEPARATOR '|'), '|', 1) AS inv_16,
  SUBSTRING_INDEX(GROUP_CONCAT(first_event      ORDER BY priority SEPARATOR '|'), '|', 1) AS first_event,
  SUBSTRING_INDEX(GROUP_CONCAT(efs_days         ORDER BY priority SEPARATOR '|'), '|', 1) AS efs_days,
  -- File that supplied each blast value (first file with a known value)
  SUBSTRING_INDEX(GROUP_CONCAT(CASE WHEN marrow_blast_pct IS NOT NULL THEN source END
                               ORDER BY priority SEPARATOR '|'), '|', 1) AS marrow_blast_source,
  SUBSTRING_INDEX(GROUP_CONCAT(CASE WHEN pb_blast_pct IS NOT NULL THEN source END
                               ORDER BY priority SEPARATOR '|'), '|', 1) AS pb_blast_source,
  GROUP_CONCAT(source ORDER BY priority SEPARATOR ';') AS source_files,   -- audit trail
  COUNT(*)                                             AS n_source_files
FROM v_clin_std
GROUP BY usi;

-- Check: exactly one row per patient ID
SELECT COUNT(*) AS rows_after_merge, COUNT(DISTINCT usi) AS unique_ids
FROM v_patient_merged;
-- Result: both 2,114.

/* =============================================================================
   STEP 6  Validate against the GDC files (clinical.tsv, follow_up.tsv)
   Question: do the merged spreadsheets give the same outcome as the GDC?
   In follow_up only one row per patient has follow_ups.first_event filled in.
   GDC writes missing values as '--, so those are filtered out.
   ============================================================================= */

-- 6a. GDC patients with an outcome
SELECT COUNT(DISTINCT `cases.submitter_id`) AS gdc_patients_with_outcome
FROM follow_up
WHERE `follow_ups.first_event` NOT IN ("'--", '');
-- Result: 2,151

-- 6b. Do outcome and days agree, patient by patient?
SELECT COUNT(*)                                                                     AS compared,
       SUM(LOWER(m.first_event) = LOWER(f.`follow_ups.first_event`))                AS event_agree,
       SUM(m.efs_days = CAST(f.`follow_ups.days_to_first_event` AS DECIMAL(10,0)))  AS days_agree
FROM v_patient_merged m
JOIN follow_up f ON f.`cases.submitter_id` = m.usi
WHERE f.`follow_ups.first_event` NOT IN ("'--", '');
-- Result: 2,114 compared; first event agrees 2,114 (100%); days agree 2,114 (100%).
-- Meaning: our merge rule ("newest file first") reproduces the GDC exactly.

-- 6c. GDC records that are not in the spreadsheets
SELECT f.`cases.submitter_id` AS gdc_only_id
FROM follow_up f
LEFT JOIN v_patient_merged m ON m.usi = f.`cases.submitter_id`
WHERE f.`follow_ups.first_event` NOT IN ("'--", '')
  AND m.usi IS NULL
LIMIT 10;
-- Result: 37 records, all lab sub-samples of children already counted
--         (e.g. TARGET-20-PAYGWX-Sorted-leukemic). Nothing is missing.


/* =============================================================================
   STEP 7  Identify unique children
   A TARGET USI looks like TARGET-21-PARBTV:
     characters 8-9   = disease code: 20 = AML, 21 = AML Induction Failure (AML-IF)
                        (NCI Office of Cancer Genomics, OCG sample codes, 2017)
     characters 11-16 = the child's 6-letter code
   AML-IF was a separate TARGET sub-project for children whose disease did not
   respond to first chemotherapy (McNeer et al., 2019). A child enrolled in both
   appears under TARGET-20 AND TARGET-21 with the same 6-letter code.
   ============================================================================= */

-- 7a. Find codes that appear under more than one ID
SELECT SUBSTRING(usi, 11, 6)                          AS patient_code,
       GROUP_CONCAT(usi ORDER BY usi SEPARATOR ' | ') AS records,
       COUNT(DISTINCT first_event)                    AS n_events,
       COUNT(DISTINCT efs_days)                       AS n_days
FROM v_patient_merged
GROUP BY patient_code
HAVING COUNT(*) > 1;
-- Result: 22 pairs, all trial AAML0531, e.g. TARGET-20-PARBTV | TARGET-21-PARBTV.
--         n_events = n_days = 1 in every pair, and age (in days), sex and trial
--         are identical too -> each pair is ONE child.
-- Decision: keep the TARGET-20 record, drop the TARGET-21 copy.
--           (The other 9 TARGET-21 records have no TARGET-20 twin and are kept.)

-- 7b. Number each child's records; TARGET-20 first. rn = 1 is the record we keep.
CREATE OR REPLACE VIEW v_patient_unique AS
SELECT *
FROM (SELECT m.*,
             SUBSTRING(usi, 11, 6) AS patient_code,
             ROW_NUMBER() OVER (PARTITION BY SUBSTRING(usi, 11, 6)
                                ORDER BY SUBSTRING(usi, 8, 2) = '21', usi) AS rn
      FROM v_patient_merged m) t;

-- Checks
SELECT SUM(rn = 1) AS unique_children, SUM(rn > 1) AS duplicate_records
FROM v_patient_unique;
-- Result: 2,092 unique children, 22 duplicate records (2,114 - 22 = 2,092).

SELECT trial, COUNT(*) AS children
FROM v_patient_unique
WHERE rn = 1
GROUP BY trial WITH ROLLUP;          -- the row with trial = NULL is the total
-- Result: AAML1031 1,078, AAML0531 776, AAML03P1 100, AAML0631 71, CCG2961 67; total 2,092.


/* #############################################################################
   PART C  BUILD THE MODEL TABLE
   ############################################################################# */

/* =============================================================================
   STEP 8a  Mark every record as kept or excluded (view v_model_all)
   All 2,114 records stay in this view with an exclusion reason, so every
   exclusion can be counted and explained (check C1).

   Eligibility follows the project proposal:
     1. patients younger than 18 years
     2. acute promyelocytic leukemia (APL; FAB M3) excluded
   Exclusion reason (the first one that applies):
     1. Duplicate record (TARGET-21 copy)  -> from Step 7
     2. APL (AAML0631 or FAB M3)           -> acute promyelocytic leukemia is a
                                              different disease with different treatment.
                                              71 children are in the APL trial AAML0631;
                                              2 more (TARGET-20-PASTSH, TARGET-20-PATCTM)
                                              are FAB M3 but were treated on AAML0531.
     3. Age 18 or over                     -> uses age_days, not the rounded age_years:
                                              under 18 = age_days < 18 * 365.25 = 6,574.5
   Children censored before day 730 are NOT excluded here (team decision); they
   are flagged in aml_model_table (exclusion_reason, in_model_cohort).
   ============================================================================= */

CREATE OR REPLACE VIEW v_model_all AS
SELECT u.*,
       CASE WHEN rn > 1                                    THEN 'Duplicate record (TARGET-21 copy)'
            WHEN trial = 'AAML0631' OR fab_category = 'M3' THEN 'APL (AAML0631 or FAB M3)'
            WHEN age_days >= 18 * 365.25                   THEN 'Age 18 or over'
            ELSE ''
       END AS exclusion_reason
FROM v_patient_unique u;


/* =============================================================================
   STEP 8b  Build aml_model_table (one row per eligible child: 1,882 rows)
   The first 22 columns have the same names and coding as aml_model_data_gdc:
     gender            'Male' / 'Female'
     race, ethnicity   as recorded; missing -> 'Unknown'
     cns_disease, flt3_itd, npm1_mutation, cebpa_mutation, t8_21, inv16
                       1 = Yes, 0 = No, NULL = unknown
     efs_time_days     event-free survival time in days
     first_event       Relapse, Induction failure, Death, Death without remission,
                       Second malignant neoplasm, or Censored
     efs_event         1 = a first event at ANY time, 0 = censored
     marrow_blast_source, pb_blast_source
                       spreadsheet that supplied the value (newest file first)
   Three more columns hold the two-year outcome:
     event_730         1    = first event ON OR BEFORE day 730
                       0    = a later event, or censored at day 730 or later
                       NULL = censored BEFORE day 730 (two-year outcome unknown)
     exclusion_reason  'Censored before day 730' for those 65 children, '' otherwise
     in_model_cohort   1 = two-year outcome known (1,817), 0 = censored early (65)
   The 65 censored-early children are kept in the table, so the team can decide
   later how to use them; the primary analysis uses in_model_cohort = 1.
   cns_disease is kept for reference only; it is NOT a predictor (Step 4c).
   ============================================================================= */

DROP TABLE IF EXISTS aml_model_table;

CREATE TABLE aml_model_table AS
SELECT CAST(usi AS CHAR(40))                    AS patient_id,
       CAST(trial AS CHAR(20))                  AS clinical_trial,
       CAST(age_days AS UNSIGNED)               AS age_days,
       ROUND(age_days / 365.25, 2)              AS age_years,
       CAST(sex AS CHAR(10))                    AS gender,
       CAST(COALESCE(race, 'Unknown') AS CHAR(60))      AS race,
       CAST(COALESCE(ethnicity, 'Unknown') AS CHAR(60)) AS ethnicity,
       CAST(wbc_10e3_per_ul  AS DECIMAL(10,1))  AS wbc_10e3_per_ul,
       CAST(marrow_blast_pct AS DECIMAL(10,1))  AS marrow_blast_pct,
       CAST(pb_blast_pct     AS DECIMAL(10,1))  AS pb_blast_pct,
       CAST(cns_disease AS UNSIGNED)            AS cns_disease,
       CAST(flt3_itd    AS UNSIGNED)            AS flt3_itd,
       CAST(npm1        AS UNSIGNED)            AS npm1_mutation,
       CAST(cebpa       AS UNSIGNED)            AS cebpa_mutation,
       CAST(t_8_21      AS UNSIGNED)            AS t8_21,
       CAST(inv_16      AS UNSIGNED)            AS inv16,
       CAST(efs_days AS UNSIGNED)               AS efs_time_days,
       CAST(first_event AS CHAR(40))            AS first_event,
       (first_event <> 'Censored')              AS efs_event,
       CAST(source_files AS CHAR(100))          AS source_files,
       CAST(marrow_blast_source AS CHAR(20))    AS marrow_blast_source,
       CAST(pb_blast_source     AS CHAR(20))    AS pb_blast_source,

       -- Two-year outcome (proposal: "Outcome Definition")
       CASE WHEN first_event <> 'Censored' AND efs_days <= 730 THEN 1
            WHEN efs_days >= 730                                THEN 0
       END                                      AS event_730,
       -- Children censored before day 730 stay in the table, flagged here
       CASE WHEN first_event = 'Censored' AND efs_days < 730 THEN 'Censored before day 730'
            ELSE ''
       END                                      AS exclusion_reason,
       (first_event <> 'Censored' OR efs_days >= 730)    AS in_model_cohort
FROM v_model_all
WHERE exclusion_reason = '';

ALTER TABLE aml_model_table ADD PRIMARY KEY (patient_id);


/* =============================================================================
   CHECKS
   ============================================================================= */

-- C1. Records per exclusion step (all 2,114 records)
SELECT IF(exclusion_reason = '', 'Included', exclusion_reason) AS step,
       COUNT(*) AS records
FROM v_model_all
GROUP BY step
ORDER BY records DESC;
-- Noted: Included 1,882; Age 18 or over 137; APL (AAML0631 or FAB M3) 73;
--           Duplicate record 22.   (Total 2,114)
-- Cohort flow:
--   2,144 patient IDs
--   -> 2,114 (-30 IDs with no clinical data)
--   -> 2,092 (-22 duplicate TARGET-21 copies)
--   -> 2,019 (-73 APL: 71 in AAML0631 + 2 FAB M3 in AAML0531)
--   -> 1,882 (-137 aged 18 or over)  = aml_model_table
-- (138 non-APL records are 18 or over; 1 of them is a TARGET-21 duplicate,
--  already counted under "Duplicate record".)


-- C2. Rows and outcomes by trial
SELECT clinical_trial,
       COUNT(*)                                          AS children,
       SUM(event_730 = 1)                                AS event_by_730,
       SUM(event_730 = 0)                                AS no_event_by_730,
       SUM(exclusion_reason = 'Censored before day 730') AS censored_before_730,
       SUM(in_model_cohort)                              AS in_model_cohort,
       ROUND(100 * SUM(event_730 = 1) / SUM(in_model_cohort), 1) AS event_rate_pct,
       SUM(efs_event = 1)                                AS event_any_time
FROM aml_model_table
GROUP BY clinical_trial WITH ROLLUP;



-- C3. Every event within 730 days is kept
SELECT IF(exclusion_reason = '', 'Included', exclusion_reason) AS step,
       COUNT(*) AS records_with_event_by_day_730
FROM v_model_all
WHERE first_event <> 'Censored' AND efs_days <= 730
GROUP BY step;
-- Noted: Included 944; Age 18 or over 63; Duplicate record 18; APL 8.
--           Only duplicates, APL and age 18+ remove an early event.


-- C4. Missing values in aml_model_table (1,882 children)
SELECT SUM(age_days IS NULL)         AS age,
       SUM(gender IS NULL)           AS gender,
       SUM(race = 'Unknown')         AS race_unknown,
       SUM(ethnicity = 'Unknown')    AS ethnicity_unknown,
       SUM(wbc_10e3_per_ul IS NULL)  AS wbc,
       SUM(marrow_blast_pct IS NULL) AS marrow_blasts,
       SUM(pb_blast_pct IS NULL)     AS pb_blasts,
       SUM(flt3_itd IS NULL)         AS flt3_itd,
       SUM(npm1_mutation IS NULL)    AS npm1,
       SUM(cebpa_mutation IS NULL)   AS cebpa,
       SUM(t8_21 IS NULL)            AS t8_21,
       SUM(inv16 IS NULL)            AS inv16
FROM aml_model_table;
-- Noted: age 0, gender 0, race_unknown 161, ethnicity_unknown 65, wbc 3,
--           marrow_blasts 131, pb_blasts 26, flt3_itd 2, npm1 14, cebpa 10,
--           t8_21 61, inv16 60.


-- C5. The age-rounding case (why age is filtered on age_days)
SELECT patient_id, age_days, age_years
FROM aml_model_table
WHERE age_years >= 18;
-- Noted: TARGET-20-PANDIX, 6,573 days = 17.996 years, shown as age_years 18.00.
--           It is under 18, so it is kept.


-- C6. Column names 
SELECT COLUMN_NAME FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'aml_model_table'
ORDER BY ORDINAL_POSITION;
--  25 columns: patient_id, clinical_trial, age_days, age_years, gender,
--   race, ethnicity, wbc_10e3_per_ul, marrow_blast_pct, pb_blast_pct, cns_disease,
--   flt3_itd, npm1_mutation, cebpa_mutation, t8_21, inv16, efs_time_days,
--   first_event, efs_event, source_files, marrow_blast_source, pb_blast_source,
--   event_730, exclusion_reason, in_model_cohort



/* =============================================================================
   USING THE TABLE
   Export aml_model_table as CSV (1,882 rows) and load it into Python.
     Primary analysis   in_model_cohort = 1 (1,817 children), outcome event_730
     Censored early     in_model_cohort = 0 (65 children), event_730 is NULL
   ============================================================================= */

SELECT * FROM aml_model_table;


/* =============================================================================
   DECISIONS
   [x] Age limit: under 18 only (proposal).
   [x] APL = trial AAML0631 OR FAB M3 (73 children; proposal: "APL; FAB M3 excluded").
   [x] Duplicate TARGET-21 copies removed (22).
   [x] Children censored before day 730 kept in the table (65), flagged by
       exclusion_reason and in_model_cohort = 0; event_730 is NULL for them.
   [x] Column names match aml_model_data_gdc, plus event_730, exclusion_reason,
       in_model_cohort.
   [ ] CNS disease: agree not to use it (96% "Yes" in AAML1031).
   [ ] Model 1: age, sex, race, ethnicity only, or also WBC and blast %?
   [ ] Trial: include it or adjust for it (event rates differ by trial; see C2).

   References
   McNeer, N. A., et al. (2019). Genetic mechanisms of primary chemotherapy
     resistance in pediatric acute myeloid leukemia. Leukemia, 33(8), 1934-1943.
   National Cancer Institute, Office of Cancer Genomics. (2017). OCG sample codes.
     https://ccgdata.cancer.gov/sites/default/files/OCG%20Sample%20Codes_finalized%2005%202017.pdf
   ============================================================================= */
