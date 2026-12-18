"""
TARGET-AML: Predicting a two-year first event in pediatric AML
INFO-I501, Fall 2026, Group 04

Runs the whole analysis from the command line, in order:
  1. Descriptive analysis   03_Descriptive_Analysis/Python/TARGET_AML_descriptive_analysis.ipynb
  2. Modeling (Model 1 vs Model 2)   Main Code/python/TARGET_AML_Modeling.ipynb

Both notebooks read the modeling table from data/aml_model_table.csv
(a CSV export of the MySQL table aml_model_table, built by the SQL in
02_Data_Preparation/sql). Executed copies of the notebooks, with all
tables and figures, are written to outputs/.

Usage
  python main.py                 run both notebooks
  python main.py --only desc     run only the descriptive notebook
  python main.py --only model    run only the modeling notebook
  python main.py --export        (one time) export aml_model_table from MySQL
                                 to data/aml_model_table.csv, then stop
"""
import argparse
import os
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent
DATA_CSV = ROOT / "data" / "aml_model_table.csv"
OUTPUTS = ROOT / "outputs"
NOTEBOOKS = {
    "desc": ROOT / "03_Descriptive_Analysis" / "Python" / "TARGET_AML_descriptive_analysis.ipynb",
    "model": ROOT / "Main Code" / "python" / "TARGET_AML_Modeling.ipynb",
}
NULL = "\\N"   # how missing values (SQL NULL) are written in the CSV


def export_from_mysql(host, database):
    """Read aml_model_table from MySQL and save it as data/aml_model_table.csv."""
    import pandas as pd
    import MySQLdb
    from getpass import getpass

    conn = MySQLdb.connect(host=host, user=input("MySQL username: ").strip(),
                           passwd=getpass("MySQL password: "), db=database,
                           charset="utf8mb4")
    try:
        data = pd.read_sql("SELECT * FROM aml_model_table ORDER BY patient_id", conn)
    finally:
        conn.close()
    DATA_CSV.parent.mkdir(exist_ok=True)
    data.to_csv(DATA_CSV, index=False, na_rep=NULL)
    print(f"Saved {len(data):,} rows x {data.shape[1]} columns to {DATA_CSV}")


def run_notebook(path):
    """Execute one notebook top to bottom in its own folder; save the executed copy."""
    import nbformat
    from nbclient import NotebookClient

    print(f"\n=== Running {path.relative_to(ROOT)}")
    start = time.time()
    nb = nbformat.read(path, as_version=4)
    client = NotebookClient(nb, timeout=None, kernel_name="python3",
                            resources={"metadata": {"path": str(path.parent)}})
    client.execute()
    OUTPUTS.mkdir(exist_ok=True)
    out = OUTPUTS / path.name.replace(".ipynb", "_executed.ipynb")
    nbformat.write(nb, out)
    print(f"    done in {time.time() - start:.0f} s -> {out.relative_to(ROOT)}")


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--only", choices=list(NOTEBOOKS), help="run one notebook only")
    parser.add_argument("--export", action="store_true",
                        help="export aml_model_table from MySQL to data/aml_model_table.csv")
    parser.add_argument("--host", default="localhost", help="MySQL host (for --export)")
    parser.add_argument("--database", default="I501_Fall2026_rshirad_group04_db",
                        help="MySQL database (for --export)")
    args = parser.parse_args()

    if args.export:
        export_from_mysql(args.host, args.database)
        return

    if not DATA_CSV.exists():
        sys.exit(f"Data file not found: {DATA_CSV}\n"
                 "Download the repository again, or build it with: python main.py --export")

    os.environ["AML_DATA_CSV"] = str(DATA_CSV)   # the notebooks read the data from here
    for key in ([args.only] if args.only else ["desc", "model"]):
        run_notebook(NOTEBOOKS[key])
    print("\nAll done. Executed notebooks are in outputs/; figures are saved next to each notebook.")


if __name__ == "__main__":
    main()
