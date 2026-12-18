# Descriptive Analysis Findings

**Notebook:** [`../Python/TARGET_AML_descriptive_analysis.ipynb`](../Python/TARGET_AML_descriptive_analysis.ipynb)
**Figures:** See the [rerun notebook](../Python/TARGET_AML_descriptive_analysis.ipynb) for current outputs and the [figure index](../Figures/readme.md) for the earlier PNGs.

**Data:** `aml_model_table`: 1,882 children under 18 with AML (APL and duplicate records removed).
**Analysis cohort:** the 1,817 children whose two-year outcome is known (`in_model_cohort = 1`).
**Outcome:** `event_730` = 1 if the first event (relapse, treatment not working, death, or a second cancer) happened on or before day 730, otherwise 0.

---

## 1. Data quality

| Check (all 1,882 children) | Result |
|---|---|
| Duplicate patient IDs | 0 |
| Age 18 or older | 0 |
| Negative WBC | 0 |
| Marrow or blood blasts outside 0–100% | 0 |
| Negative follow-up time | 0 |
| `event_730` not matching the follow-up data | 0 |
| Children in the cohort without an outcome | 0 |
| Marrow blasts below 20% (unusual) | 74 |
| Marrow blasts exactly 0% (unusual) | 7 |

- **No impossible values were found**, and the outcome label agrees with the follow-up data for every child.
- **74 children have marrow blasts below 20%.** 20 of them carry t(8;21) or inv(16), which define AML at any blast count. These values are plausible and are **kept**.
- **Seven children had recorded marrow blasts of exactly 0%.** Both notebooks retain these values. The descriptive notebook flags them for source review.

## 2. Missing data

| Predictor | Missing, known outcome (n = 1,817) | Missing, all (n = 1,882) |
|---|---|---|
| Race ("Unknown") | 151 (8.3%) | 161 (8.6%) |
| Bone marrow blasts | 125 (6.9%) | 131 (7.0%) |
| Ethnicity ("Unknown") | 59 (3.2%) | 65 (3.5%) |
| t(8;21) | 56 (3.1%) | 61 (3.2%) |
| inv(16) | 55 (3.0%) | 60 (3.2%) |
| Peripheral blood blasts | 23 (1.3%) | 26 (1.4%) |
| NPM1 | 14 (0.8%) | 14 (0.7%) |
| CEBPA | 10 (0.6%) | 10 (0.5%) |
| FLT3-ITD | 2 (0.1%) | 2 (0.1%) |
| WBC | 0 | 3 (0.2%) |
| Age, sex | 0 | 0 |

- **Little is missing.** No predictor is missing for more than 9% of children.
- The seven recorded 0% marrow-blast values count as recorded observations.
- The tables distinguish missing genetic test results from recorded negatives. See the main notebook for model preprocessing.

## 3. The outcome

- **About half the children had an event.** Of the 1,817 with a known outcome, **944 (52.0%)** had a first event by day 730. The approximate 95% confidence interval is **49.7% to 54.3%**.
- **The two groups are almost the same size** (52.0% event vs 48.0% no event), so the model needs no special handling for an uneven split.
- **Most events happen early.** 944 of all 1,011 first events (**93.4%**) happened within two years, so day 730 is a good cut-off.

**By trial:**

| Trial | Children | Events | Event rate | 95% CI |
|---|---|---|---|---|
| AAML03P1 | 93 | 46 | 49.5% | 39.3–59.6% |
| AAML0531 | 713 | 341 | 47.8% | 44.2–51.5% |
| AAML1031 | 945 | 507 | 53.7% | 50.5–56.8% |
| CCG2961 | 66 | 50 | **75.8%** | 65.4–86.1% |
| All | 1,817 | 944 | 52.0% | 49.7–54.3% |

- **CCG2961, the oldest trial, stands out:** about 3 in 4 children had an event, against about 1 in 2 in the others.
- **Exploratory binomial comparison.** The pooled event rate in the other trials implies about 33.7 events among 66 children. CCG2961 had 50 observed events. The comparison describes a difference across trials.

- **Trial is not a predictor** in Model 1 or Model 2, because a new patient is not on one of these trials. The notebook describes the trial differences. A trial-adjusted sensitivity analysis remains follow-up work.

## 4. Numeric predictors

Known-outcome cohort (n = 1,817):

| Predictor | Median (IQR) | Mean (SD) | Skewness | Excess kurtosis |
|---|---|---|---|---|
| Age (years) | 9.2 (2.8–14.1) | 8.8 (5.8) | −0.03 | −1.44 |
| WBC (×10³/µL) | 28.3 (9.4–86.8) | 69.5 (98.8) | 2.75 | 10.64 |
| Bone marrow blasts (%) | 70 (44.48–85) | 63.69 (24.95) | −0.57 | −0.72 |
| Peripheral blood blasts (%) | 43 (12–73) | 43.7 (31.9) | 0.10 | −1.37 |

- **Age has two peaks**: infants and toddlers (0–2.5 years) and teenagers (12–18 years). The mean and median fall in the dip between them, so they don't describe a typical child well. Age groups or a non-linear age term may fit better.
- **WBC is strongly right-skewed**: most children have a low or moderate count, and a few have very high counts (up to 918.5). The high values are real and are kept. On the **log10 scale** it is almost symmetric (skewness 2.75 → −0.13), The log-scale plot is exploratory. The main notebook uses WBC on its original scale before standardization.

- **Bone marrow blasts are high in most children** (peak around 90%) and slightly left-skewed.
- **Peripheral blood blasts are spread widely**, and **0% is the most common value**. That is clinically expected (blasts are often still only in the marrow, especially with a low WBC), so these zeros are kept as real values.
- **Standard errors of the mean are small** (for example 0.14 years for age), so the means are estimated precisely even where they summarise the data poorly.

See the [descriptive notebook](../Python/TARGET_AML_descriptive_analysis.ipynb) for the current median and interquartile range plot.

## 5. Categorical predictors

- **Sex:** fairly balanced (52.3% male, 47.7% female).
- **Race:** mostly White (72.0%), then Black (11.8%), Asian (4.6%) and Other (3.2%); 8.3% Unknown. The Asian and Other groups are small (84 and 59 children), so their results are less precise.
- **Ethnicity:** 18.0% Hispanic or Latino, 78.8% not, 3.2% Unknown.
- **Trial:** mostly AAML1031 (52.0%) and AAML0531 (39.2%); AAML03P1 (5.1%) and CCG2961 (3.6%) are small.
- **Genetic markers:** each is positive in a minority of children: FLT3-ITD 16.1%, t(8;21) 14.2%, inv(16) 10.6%, NPM1 7.3%, CEBPA 5.6%.

## 6. The 65 children censored before day 730

These children left follow-up event-free before two years, so their outcome is unknown. Compared with the analysis cohort they were:

- **older** (median age 11.8 vs 9.2 years),
- **lower WBC** (median 13.6 vs 28.3 ×10³/µL), usually a lower-risk feature,
- slightly **more often male** (58.5% vs 52.3%),
- mostly from **AAML1031** (46 of 65, 70.8%), the newest trial, with shorter follow-up (median 162 days).

These children make up 3.5% of the eligible cohort. Their outcomes at two years are unknown. The descriptive notebook compares their characteristics with those of the known-outcome cohort.

Leaving them out also hardly changes any predictor: percentages differ by at most 0.7 points, and medians and shapes are almost identical between the 1,882 and the 1,817 children.

## 7. Modeling handoff

For the final feature sets, preprocessing, and held-out results, see the [main modeling notebook](../../Main%20Code/python/TARGET_AML_Modeling.ipynb).
