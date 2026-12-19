# Group 5: Hidden Tremor Signals in Routine ECGs

Binary classification of Parkinson's disease (ICD-10 G20) versus sex- and age-matched
controls, using routine 12-lead ECG machine measurements and 3 to 12 Hz waveform tremor
features from MIMIC-IV-ECG. INFO-I501, MS Health Informatics, IU Indianapolis, Fall 2026.

## Individual contribution
- Braxton Phillips: Repository and pipeline architecture, cohort construction, analysis modules and the run_analysis orchestrator, report-flag validation, review and merge of all pull requests, and the real-data runs on the JupyterHub.
- Jordan A. McGee: Reviewed cohort and model-results outputs, flagged the case-count mismatch for technical follow-up, and interpreted the ROC/AUC and calibration results for the project presentation.
- Omoikhefe Oarhe: Development and validation of ECG waveform-summary, data-quality, and bootstrap effect-size analysis modules; analysis-output validation, testing, and interpretation.
- Umutoni Jotham: Contributed to project development, reviewed project materials and analysis results, supported the interpretation of findings, and helped prepare the final presentation and report.

## Overview
Parkinson's disease produces a rest tremor that may leave a measurable artifact in a routine
ECG. We asked whether 3 to 12 Hz tremor-band features from the ECG waveform add discriminative
information beyond the standard machine-measured features (rate, intervals, axes) for separating
patients with an ICD-10 G20 diagnosis from matched controls. The cohort was built from
MIMIC-IV-ECG linked to diagnosis codes, one ECG per patient, with cases matched to up to three
controls on sex exactly and age within five years. Two models, logistic regression and gradient
boosting, were compared on standard features alone and on standard plus tremor features, and
evaluated on a patient-grouped held-out test set.

## Key result
The result is a null. On 1,292 cases and 3,876 matched controls (5,168 patients), the standard
measurements discriminated only modestly above chance (test AUC about 0.60), and adding the
tremor features did not improve it (paired change in AUC of -0.010 for logistic regression,
p = 0.24, and +0.014 for gradient boosting, p = 0.35, both confidence intervals spanning zero).
Age was the strongest predictor in both models despite age matching. Full numbers are in
results.md.

## Reproducing
See docs/RUNBOOK.md for the full procedure from an empty server. In brief, on a machine with
credentialed MIMIC-IV-ECG access and the shared database:

    export PYTHONPATH=src:tools
    pytest
    python -m tremor.bootstrap
    python -m tremor.cohort --env prod
    python -m tremor.run_analysis --env prod --part all
    python tools/check_outputs.py --root reports/real --part all

## Data governance
This repository contains no patient data. MIMIC-IV-ECG is credentialed under PhysioNet, and all
real data, credentials, and generated outputs stay out of version control (see AGENTS.md and
docs/DATA_GOVERNANCE.md). Every test runs on synthetic fixtures with no database or network.
This is a course research exercise, not a diagnostic tool.

## Tech stack
Python 3.11 and MySQL 8, with mysql-connector-python, wfdb, numpy, scipy, pandas, scikit-learn,
matplotlib, and python-dotenv, tested with pytest. Work was tracked through Git and GitHub issues
and pull requests.
