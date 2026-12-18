# Model 1 · Clinical Predictors

The final clinical feature set includes age at diagnosis, white blood cell count, bone marrow blast percentage, and peripheral blood blast percentage.

The [main modeling notebook](../Main%20Code/python/TARGET_AML_Modeling.ipynb) fits a decision tree, logistic regression, and random forest with this feature set. For each validation split, it learns continuous-variable imputation and scaling from the fitting subset. The clinical and clinical + genetic feature sets use the same patient splits.

See the [shared held-out results](../README.md#held-out-results).
