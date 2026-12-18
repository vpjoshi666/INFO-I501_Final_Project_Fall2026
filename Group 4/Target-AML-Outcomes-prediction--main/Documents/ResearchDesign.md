# Research Design

**INFO-I501 Introduction to Informatics, Fall 2026 — Group 04**

## Research Question

Among children with acute myeloid leukemia (AML), how well do clinical and demographic features predict a first event within 730 days of diagnosis, and does adding genetic markers improve prediction?

**First event:** relapse, induction failure, death, death without remission, or a second malignant neoplasm.

## Hypotheses and Statistical Comparison

- **Null hypothesis (H₀):** Adding genetic markers does not improve Model 2’s predictive performance over Model 1.
- **Alternative hypothesis (H₁):** Model 2 has higher ROC-AUC than Model 1.
- **Primary comparison:** Calculate the paired difference, `ΔAUC = AUC(Model 2) − AUC(Model 1)`, on the same held-out patients. Use a paired bootstrap to estimate a 95% confidence interval. A positive interval supports improved AUC; an interval containing zero does not establish improvement.

## Data Source and Construction

- **Source:** National Cancer Institute (NCI) Genomic Data Commons (GDC), TARGET-AML project.
- **Integration:** Five TARGET-AML clinical spreadsheets were merged in MySQL to create one record per child.
- **Outcome validation:** GDC `clinical.tsv` and `follow_up.tsv` were cross-referenced to validate event and follow-up timing.
- **Analysis table:** `aml_model_table`, containing 1,882 children after the documented cohort exclusions.

## Outcome: `event_730`

The binary outcome indicates whether a first event occurred on or before day 730 after diagnosis.

| Value | Meaning |
|---|---|
| `1` | First event occurred on or before day 730 |
| `0` | Follow-up reached at least day 730 without a first event |
| Missing | Follow-up ended before day 730 without an observed first event; two-year status is unknown |

## Cohort Derivation

| Cohort step | Children |
|---|---:|
| Patient IDs in source spreadsheets | 2,144 |
| Removed IDs with no clinical data | −30 |
| Removed duplicate TARGET-21 copies of TARGET-20 children | −22 |
| Removed APL cases (AAML0631 trial or FAB M3) | −73 |
| Removed patients aged 18 or older | −137 |
| **Final analysis table (`aml_model_table`)** | **1,882** |
| **Known two-year outcome** | **1,817** |
| Event by day 730 | 944 (52.0%) |
| No event by day 730 | 873 (48.0%) |
| Censored before day 730 | 65 |

The 65 children censored before day 730 are excluded from the primary binary analysis because their two-year status is unknown. They are not classified as “no event.”

## Predictors and Models

The feature-selection notebook’s saved sets indicate the following predictors. Confirm these against `TARGET_AML_Modeling.ipynb`.

| Model | Predictors |
|---|---|
| **Model 1 — Clinical** | Age, an `infant_under_2` indicator, sex, grouped race, log-transformed WBC, bone marrow blast percentage, and peripheral blood blast percentage |
| **Model 2 — Clinical + genetic** | Model 1 predictors plus FLT3-ITD, NPM1, CEBPA, t(8;21), and inv(16) |

Ethnicity was considered during screening but was not retained in the saved feature set. CNS disease is retained for descriptive reference but excluded from the models. Clinical trial membership is used to examine cohort differences and support cross-trial evaluation, rather than as a primary predictor.

## Analysis Plan

1. **Describe the cohort and data quality.** Summarize predictor distributions, missingness, and event rates across relevant groups.

2. **Prepare predictors.** Encode categorical variables, impute missing values, and apply transformations using training data only. The feature-selection notebook uses log-transformed WBC and an under-two age indicator. Verify zero-valued marrow blast records against the source definition before treating them as missing.

3. **Select features and build models.** Use logistic regression as the primary classifier for Models 1 and 2; evaluate a decision tree as a secondary analysis. Feature screening may use outcome association tests, correlation checks, and cross-validated model performance. Conduct all feature selection, preprocessing, and tuning within training folds to avoid leakage.

4. **Validate and compare performance.** Use identical data splits for both models. Keep the 20% stratified test set untouched until the analysis is finalized. Report ROC-AUC, balanced accuracy, sensitivity, specificity, and calibration, alongside a majority-class baseline. Estimate confidence intervals for the metrics and paired AUC difference. Select any classification threshold using training data only.

## Limitations

- The primary outcome is binary and does not retain the timing of events; time-to-event analyses will be complementary.
- Some predictors have missing values, and some genetic-marker groups are small.
- Event rates differ across trials, potentially reflecting treatment era and cohort composition.
- Race is a sensitive predictor; its inclusion should be justified and subgroup performance reported.
- Results are for research and educational evaluation. They do not establish causal effects or clinical utility.
