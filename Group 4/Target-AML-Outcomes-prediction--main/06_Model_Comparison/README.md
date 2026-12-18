# Model Comparison

The [main modeling notebook](../Main%20Code/python/TARGET_AML_Modeling.ipynb) compares clinical and clinical + genetic feature sets for decision tree, logistic regression, and random forest. It evaluates both sets on the same 364 held-out patients and includes a majority-class benchmark.

Model settings are selected using mean AUROC on ten repeated stratified validation splits. Each classifier and feature set uses the cutoff with the highest mean validation Youden's J among 41 values from 0.30 to 0.70. The notebook reports held-out metrics and ROC curves for both feature sets and shows confusion matrices for both feature sets. See the [results table](../README.md#held-out-results).

Paired confidence intervals for performance differences, calibration, and cross-trial validation remain follow-up work.
