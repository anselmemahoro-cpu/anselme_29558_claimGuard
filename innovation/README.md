# ClaimGuard: Innovation (User interface)

**Student:** NIYIMBONERA Mahoro Anselme, **ID** 29558, **group** wed
**PDB:** `wed_29558_anselme_claim_db` (Oracle Database 21c Express Edition)

## What it does
A small web app (Python **Flask**) that lets claims officers and auditors use the ClaimGuard database in a browser, beyond SQL Developer.

| Page | Who (database user) | What it does in Oracle |
|---|---|---|
| **Claims** | `officer1` | Reads the view `vw_claim_report`: KPIs (claims, flagged, total, average) and the latest 50 claims, with filters |
| **Register a claim** | `officer1` | **Calls the PL/SQL procedure `pr_register_claim`** with bind variables, then COMMIT (or ROLLBACK on error) |
| **Audit log** | `auditor1` | Reads `audit_log` (read-only): the latest attempts and the number of ALLOWED and DENIED per user |

## Why Flask and not Oracle APEX (change from Phase 0)
In Phase 0 I named Oracle APEX. Oracle Database 21c Express Edition does not include APEX: it must be downloaded and installed with a web listener (ORDS) as a separate product. I kept the same innovation option (**User interface**: an app that calls my PL/SQL procedures) and used Flask with the `python-oracledb` driver, which connects to my PDB directly and needs no Oracle client.

## Tool versions
Python 3.10 or newer, Flask 3.x, python-oracledb 2.x (thin mode), Oracle Database 21c XE.

## How to connect it to my PDB (no secrets in GitHub)
1. Install the two packages: `pip install -r requirements.txt`
2. The database users `officer1` and `auditor1` come from `plsql/triggers/18_security_roles.sql`. Their passwords are **not stored in the code**: they are read from environment variables.
3. In a Command Prompt, in this folder:
   ```
   set CLAIM_DSN=localhost:1521/wed_29558_anselme_claim_db
   set OFFICER_PASSWORD=<officer1_password>
   set AUDITOR_PASSWORD=<auditor1_password>
   python app.py
   ```
4. Open http://127.0.0.1:5000 in the browser. The page header shows the PDB name `WED_29558_ANSELME_CLAIM_DB` read from the database.

## How to run the live demo (about 3 minutes)
1. **Claims page:** KPIs and the table come from the database (1000 claims, 247 flagged as fraud in the loaded data).
2. **Register a claim** with the default values. On a **weekend** that is not a holiday, the claim is accepted: "Claim ... registered". On a **weekday or holiday** the Phase VI trigger refuses it and the red message `ORA-20101 ... DENIED ...` appears.
   - Demoing on a weekend and want to show the denial? Run `02_demo_make_today_a_holiday.sql` first, and `03_demo_remove_temporary_holiday.sql` afterwards.
3. **Audit log page:** the new row is there under `OFFICER1`, with `DENIED` or `ALLOWED`, the table, the action and the reason.
4. Try an invalid value (for example policy `999999999`): the procedure answers with its own message, and nothing is saved.
5. After the demo run `04_cleanup_demo_claims.sql` (weekend only) to remove the demo claims.

## Security of the innovation
- **Least privilege:** the app never uses `anselme_admin`. `officer1` has only `EXECUTE` on `pr_register_claim` and `SELECT` on `vw_claim_report`; `auditor1` has only `SELECT` on `audit_log`. Neither can INSERT, UPDATE or DELETE a table, so **the app cannot bypass the PL/SQL rules**. Even if it could, the Phase VI triggers would still deny the change and write a DENIED row.
- **SQL injection:** values are sent as bind variables or procedure arguments, never concatenated into SQL text. The only text placed in SQL is the schema name from a setting, not from the user.
- **HTML injection:** every value is escaped before it is shown.
- **Secrets:** passwords come from environment variables (`.env.example` has placeholders only). The server listens on `127.0.0.1` only.
- **Transactions:** the procedure does not commit; the app commits on success and rolls back on any error (design answer 5).

## Files
| File | Purpose |
|---|---|
| `app.py` | The web app |
| `requirements.txt` | Python packages |
| `.env.example` | Placeholders for the environment variables |
| `01_check_innovation_access.sql` | Shows the two users and exactly what they may do |
| `02_` / `03_demo_*.sql` | Temporary holiday for a weekend demo, and its removal |
| `04_cleanup_demo_claims.sql` | Removes the demo claims |
| `screenshots/` | Evidence: the three pages, a denied registration and the audit row |
