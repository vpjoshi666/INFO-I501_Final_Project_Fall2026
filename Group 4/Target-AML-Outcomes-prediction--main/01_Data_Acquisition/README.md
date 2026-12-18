# 01. Data Extraction
This stage documents the acquisition and initial loading of clinical data from the Therapeutically Applicable Research to Generate Effective Treatments (TARGET) Acute Myeloid Leukemia (AML) project into the group's relational database.

The TARGET initiative was established to support research into the molecular characteristics of childhood cancers and improve the development of effective treatments (National Cancer Institute [NCI], n.d.-a).

## Overview
- **Extraction scope:** Retrieved open-access clinical data from the NCI Genomic Data Commons (GDC) for the TARGET-AML project and imported the source files into the group's MariaDB database.
- **Purpose:** To consolidate the source datasets in a centralized relational database, enabling systematic exploration, validation, and integration using SQL.
- **Subsequent stage:** Data cleaning, reconciliation of overlapping patient records, and construction of the analytical dataset are performed in [data preparation](../02_Data_Preparation/).


## 2. Data Source and Scope



The clinical data were obtained from the NCI Genomic Data Commons, a centralized repository that supports the storage, harmonization, and distribution of cancer genomic and associated clinical datasets (Heath et al., 2021).

| Attribute | Description |
|---|---|
| Program | TARGET (Therapeutically Applicable Research to Generate Effective Treatments) |
| Project | TARGET-AML |
| Disease | Pediatric Acute Myeloid Leukemia |
| Data repository | NCI Genomic Data Commons |
| Project URL | https://portal.gdc.cancer.gov/projects/TARGET-AML |
| Access level | Open access |
| Patient population | Children and young adults enrolled in Children's Oncology Group (COG) clinical trials |
| Clinical Spreadsheet Version | `dated 20 July 2023` |
| GDC data release | 38.0 (August 31, 2023) |
| Download date | `October 12, 2026` |

**Data access and privacy:** Only publicly available, de-identified data were downloaded. No controlled-access data or personally identifiable patient information was used. The GDC distinguishes open-access data from controlled-access data, with the latter requiring appropriate authorization through dbGaP (NCI, n.d.-b).

## 3. Files Retrieved

The extraction included two categories of files: clinical supplement spreadsheets containing the primary research variables and GDC clinical TSV files used for independent validation.

### 3.1 Clinical Supplement Files (Primary Data)

Five clinical supplement spreadsheets were retrieved from the TARGET-AML project page under the *Clinical Supplement* category.

| Source file | Imported MySQL table |
|---|---|
| `TARGET_AML_ClinicalData_Discovery_20230720` | `target_aml_discovery` |
| `TARGET_AML_ClinicalData_Validation_20230720` | `target_aml_validation` |
| `TARGET_AML_ClinicalData_LowDepthRNAseq_20230720` | `target_aml_lowdepth` |
| `TARGET_AML_ClinicalData_AML1031_20230720` | `target_aml_aaml1031` |
| `TARGET_AML_ClinicalData_AAML1031_AAML0631_additionalCases` | `target_aml_additional` |

**Dataset coverage:**

- Total source records across the five spreadsheets: **2,698 rows**.
- Unique patient identifiers across the source files: **2,144**.
- Patient records overlap across multiple clinical supplements.

The TARGET-AML dataset includes clinical and molecular information from pediatric AML studies conducted through COG clinical trials (Bolouri et al., 2018).

These five files represent different study subsets and data collections rather than five independent patient populations. Consequently, the records are not simply appended together. Patient-level integration and reconciliation of overlapping records are performed during [data preparation](../02_Data_Preparation/).

### 3.2 GDC Clinical Files (Outcome Validation)

Two additional TSV files were retrieved from the GDC clinical data download.

| Source file | Imported MySQL table | Purpose |
|---|---|---|
| `clinical.tsv` | `clinical` | Cross-validation of patient identifiers and demographic information |
| `follow_up.tsv` | `follow_up` | Validation of first-event information and time to first event |

**Role in the analysis:** These files provide an independent reference for checking clinical information and outcome definitions. They are not used as direct predictors or model input features.

## 4. Data Import and Initial Processing

The source files were imported using phpMyAdmin. The following steps were applied to standardize the files and maintain consistency across the database.

1. **File conversion:** The first worksheet of each clinical supplement spreadsheet was exported as a CSV file using UTF-8 encoding.
2. **Column standardization:** Column names were converted to lowercase snake_case to maintain consistent SQL naming conventions.
   - Example: `TARGET USI` → `target_usi`
   - Example: `t(8;21)` → `t_8_21`
3. **Database import:** CSV files were imported into the group database using phpMyAdmin. Each clinical supplement was assigned its corresponding raw table name.
4. **TSV import:** The `follow_up.tsv` file was imported using a tab character as the field delimiter.
5. **Import validation:** Row counts were checked against the original source files to identify incomplete or unsuccessful imports. These checks are documented in Step 1 of the SQL preparation script.

**Database:** `I501_Fall2026_rshirad_group04_db`

**Data integrity principle:** The imported raw tables are retained as source-level records and are not modified during subsequent cleaning. All transformations, standardization, and reconciliation are performed through SQL views and the final analytical table in [data preparation](../02_Data_Preparation/).

## 5. Tools and Technical Environment

| Component | Technology |
|---|---|
| Source repository | NCI Genomic Data Commons |
| Database | MariaDB 10.11 (MySQL 8 compatible) |
| Database interface | phpMyAdmin |
| File conversion | Microsoft Excel |
| Data formats | XLSX, CSV (UTF-8), TSV |
| Transformation language | SQL |

## 6. Output and Handoff

The current preparation SQL reads the five clinical supplement tables and the `follow_up` validation table. The GDC `clinical` file is listed above as a demographic reference.

| Output | Description |
|---|---|
| `target_aml_discovery` | Discovery cohort clinical data |
| `target_aml_validation` | Validation cohort clinical data |
| `target_aml_lowdepth` | Low-depth RNA sequencing cohort clinical data |
| `target_aml_aaml1031` | AAML1031 clinical data |
| `target_aml_additional` | Additional AAML1031/AAML0631 cases |
| `follow_up` | Follow-up information for outcome validation |

The resulting database tables serve as inputs to:

[Data preparation SQL](../02_Data_Preparation/sql/TARGET_AML_model_table_analysis.sql)

The next stage focuses on:

- Identifying and reconciling overlapping patient records.
- Resolving inconsistencies in clinical variables across source files.
- Standardizing variable formats and handling missing values.
- Validating outcome information against the GDC follow-up data.
- Constructing the final patient-level analytical dataset for model development.

## 7. Data Governance and Citation

No original source data files are committed to this repository. Researchers wishing to reproduce the analysis must download the corresponding files directly from the NCI GDC TARGET-AML project.

All research outputs based on TARGET data must follow the initiative's data-use and publication guidelines. TARGET requests that researchers acknowledge the initiative and cite the relevant dataset in accordance with its publication guidance (NCI, n.d.-c).

**Official TARGET acknowledgement:**

"The results published here are in whole or part based upon data generated by the Therapeutically Applicable Research to Generate Effective Treatments initiative, phs000218. The data used for this analysis are available at the Genomic Data Commons (https://portal.gdc.cancer.gov)."

**Official guidelines:**  
https://www.cancer.gov/ccg/research/genome-sequencing/target/using-target-data

## 8. Important Data Considerations

The clinical supplement files contain overlapping patient records, and certain clinical variables may have conflicting values across source files. For example, CNS status may differ between records associated with the same patient.

These discrepancies are intentionally preserved in the raw tables. They are investigated and addressed during the data preparation stage using documented reconciliation rules rather than being resolved during extraction.

This separation maintains the traceability of the original source data and ensures that subsequent analytical decisions can be reviewed and reproduced.

## 9. Limitations of the Source Data
* **Retrospective:** The data was collected for the original trials, not for this question.
* **Treatment eras:** The trials span several years, and treatment changed between them, which can change how predictors relate to outcomes.
* **Inconsistent fields:** Some values are missing or recorded differently across files (for example CNS status). These are handled in [data preparation](../02_Data_Preparation/).
* **Open-access subset:** Only open-access clinical fields are used; detailed genomic data is controlled-access and not included.
---

## References

Bolouri, H., Farrar, J. E., Triche, T., Jr., Ries, R. E., Lim, E. L., Alonzo, T. A., Ma, Y., Moore, R., Mungall, A. J., Marra, M. A., Zhang, J., Ma, X., Liu, Y., Liu, Y., Guidry Auvil, J. M., Davidsen, T. M., Gesuwan, P., Hermida, L. C., Salhia, B., ... Meshinchi, S. (2018). The molecular landscape of pediatric acute myeloid leukemia reveals recurrent structural alterations and age-specific mutational interactions. *Nature Medicine, 24*(1), 103–112. https://doi.org/10.1038/nm.4439

Heath, A. P., Ferretti, V., Agrawal, S., et al. (2021). The NCI Genomic Data Commons. *Nature Genetics, 53*(3), 257–262. https://doi.org/10.1038/s41588-021-00791-5

National Cancer Institute. (n.d.-a). *Therapeutically Applicable Research to Generate Effective Treatments (TARGET).* https://www.cancer.gov/about-nci/organization/dcb/research-programs/past-programs/target

National Cancer Institute. (n.d.-b). *Data access policies.* NCI Genomic Data Commons. https://gdc.cancer.gov/access-data/data-access-policies

National Cancer Institute. (n.d.-c). *Citing TARGET in publications and presentations.* https://www.cancer.gov/ccg/research/genome-sequencing/target/using-target-data/citing

National Cancer Institute. (n.d.-d). *TARGET-AML.* NCI Genomic Data Commons. https://portal.gdc.cancer.gov/projects/TARGET-AML



