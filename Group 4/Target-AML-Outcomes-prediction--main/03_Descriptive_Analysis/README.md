# Descriptive Analysis

The [descriptive notebook](Python/TARGET_AML_descriptive_analysis.ipynb) uses `aml_model_table` to check data quality, summarize missingness and predictor distributions, compare event rates across trials, and describe the 65 children whose two-year outcomes are unknown.

The full cohort includes 1,882 children. Of the 1,817 with known outcomes, 944 had an event by day 730 and 873 remained event-free through day 730.

See the [descriptive findings](Findings/README.md) and [figure index](Figures/readme.md). The descriptive notebook retains recorded 0% marrow blasts and flags them for source review and explores WBC on a log scale. For the preprocessing used to train models, see the [main modeling notebook](../Main%20Code/python/TARGET_AML_Modeling.ipynb).
