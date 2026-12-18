# Data Preparation

Import the source tables using the [data acquisition guide](../01_Data_Acquisition/README.md). In the target MariaDB or MySQL database, run the [preparation SQL](sql/TARGET_AML_model_table_analysis.sql) in order. It reconciles overlapping records, applies the cohort exclusions, checks event timing against GDC follow-up records, and rebuilds `aml_model_table`.

Compare the outputs with the [saved SQL checks](outputs/sql_output.md). Expect 1,882 eligible children, including 944 with an event by day 730, 873 known to be event-free through day 730, and 65 censored before day 730 with no observed event. The 1,817 children with known outcomes have `in_model_cohort = 1`.

Continue to [descriptive analysis](../03_Descriptive_Analysis/) or the [main modeling notebook](../Main%20Code/python/TARGET_AML_Modeling.ipynb).
