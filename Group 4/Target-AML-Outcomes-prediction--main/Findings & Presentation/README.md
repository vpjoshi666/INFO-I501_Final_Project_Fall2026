# TARGET-AML Findings and Presentation

INFO-I501, Fall 2026, Group 04

## Research question

Does adding diagnostic genetic markers to clinical predictors improve prediction of a first event within 730 days of diagnosis in children with acute myeloid leukemia (AML)? A first event includes relapse, induction failure, death, death without remission, or a second malignant neoplasm.

## Study cohort

The eligible cohort included 1,882 children across four trials. Of these, 944 had a first event by day 730 and 873 were known to be event-free through day 730. The remaining 65 had no observed event before their follow-up ended early. The binary models used the 1,817 children with known two-year outcomes, including 364 in the held-out test set.

## Held-out results

The saved modeling analysis compared clinical predictors alone with the same four predictors plus five diagnostic genetic markers. AUROC measures how well the models rank children who had an event above children who remained event-free. Balanced accuracy averages sensitivity and specificity at the selected cutoff.

| Classifier | Clinical AUROC | Clinical + genetics AUROC | Clinical balanced accuracy | Clinical + genetics balanced accuracy |
| --- | ---: | ---: | ---: | ---: |
| Decision tree | 0.543 | 0.636 | 0.558 | 0.593 |
| Logistic regression | 0.578 | 0.660 | 0.540 | **0.638** |
| Random forest | 0.582 | **0.665** | 0.559 | 0.621 |
| Majority-class benchmark | 0.500 | 0.500 | 0.500 | 0.500 |

Adding genetic markers improved both held-out metrics for all three classifiers. Clinical + genetics random forest had the highest AUROC (0.665), and clinical + genetics logistic regression had the highest balanced accuracy (0.638). The decision tree had the largest observed AUROC gain (+0.093, using the displayed values). These results describe performance on the project's held-out split. Performance in an independent cohort remains unverified.

## Presentation materials

- Study design, predictor definitions, and evaluation procedure. [Project README](../README.md)
- Cohort characteristics, outcome distributions, and exploratory figures. [Descriptive analysis](../03_Descriptive_Analysis/)
- Full test metrics, ROC curves, and confusion matrices in the modeling notebook. [Main modeling notebook](../Main%20Code/python/TARGET_AML_Modeling.ipynb)

Presentation slides have yet to be added to this folder.
