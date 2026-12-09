"""One-step setup: builds the warehouse and the Power BI views.
Put this file in the project's main folder and run:  python setup_dashboard.py
"""
import getpass, os, subprocess, sys
from pathlib import Path
from urllib.parse import quote

try:
    import psycopg2
except ImportError:
    sys.exit("Run this first:  pip install psycopg2-binary")

ROOT = Path(__file__).resolve().parent
FILES = ["phase2/etl/03_run_pipeline.py", "phase2/data/events_summary.csv",
         "phase3/sql/03_reporting_views.sql", "phase3/sql/05_dashboard_views.sql"]
for f in FILES:
    if not (ROOT / f).exists():
        sys.exit(f"Missing file: {f}")

password = getpass.getpass("PostgreSQL password (typing stays hidden): ")
base = f"postgresql://postgres:{quote(password, safe='')}@localhost:5432/"

# create the database if it is not there yet
conn = psycopg2.connect(base + "postgres")
conn.autocommit = True
with conn.cursor() as cur:
    cur.execute("SELECT 1 FROM pg_database WHERE datname = 'the_boot_room'")
    if not cur.fetchone():
        cur.execute("CREATE DATABASE the_boot_room")
conn.close()

url = base + "the_boot_room"
env = dict(os.environ, DATABASE_URL=url, PYTHONUTF8="1", PGCLIENTENCODING="UTF8")
os.environ["PGCLIENTENCODING"] = "UTF8"
run = subprocess.run([sys.executable, str(ROOT / FILES[0])], env=env,
                     capture_output=True, text=True, encoding="utf-8")
if run.returncode != 0:
    sys.exit(run.stdout + run.stderr)

conn = psycopg2.connect(url)
with conn, conn.cursor() as cur:
    for f in FILES[2:]:
        cur.execute((ROOT / f).read_text(encoding="utf-8"))
    cur.execute("SELECT SUM(goals_for) FROM project_reporting.vw_team_match WHERE full_season = 1")
    goals = cur.fetchone()[0]
conn.close()
print(f"DONE. Check number: {goals} (should be 3997)")
