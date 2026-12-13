# ClaimGuard: Motor Accident Claims and Fraud-Flag System

## 1. Identity
| Item | Value |
|---|---|
| Project title | ClaimGuard: Motor Accident Claims and Fraud-Flag System |
| Student | NIYIMBONERA Mahoro Anselme |
| Student ID | 29558 |
| Group | wed (Wednesday) |
| Course | INSY 8311 Database Development with PL/SQL, Instructor: Eric Maniraguha |
| Database | Oracle Database 21c Express Edition |
| PDB name | `wed_29558_anselme_claim_db` |
| Admin user | `anselme_admin` (DBA role inside the PDB) |
| Tablespaces | `claim_data`, `claim_idx`, `claim_temp` |

## 2. Problem and objectives
**Problem.** Motor insurance companies often handle accident claims on paper or in spreadsheets. Claims are settled late, claims on expired policies slip through, suspicious claims go unnoticed, and nobody can prove who changed what.

**Main objective.** Build an Oracle PL/SQL database that records and controls motor accident claims from registration to payment, and protects the data with rules, auditing and access control.

**Specific objectives**
1. Store policyholders, vehicles, policies, incidents, claims and payments in 11 related tables in third normal form.
2. Refuse any claim registered on a policy that was not active on the accident date.
3. Flag claims with the fraud indicator and make them easy to review.
4. Move a claim through its stages (REGISTERED, ASSESSED, APPROVED or REJECTED, PAID, CLOSED) only through PL/SQL procedures.
5. Deny changes on weekdays and public holidays and record every attempt, allowed or denied, in an audit log.
6. Let claims officers and auditors use the data in a browser (innovation).

## 3. Data source
| Item | Value |
|---|---|
| Dataset | `insurance_claims.csv`: 1,000 anonymised motor insurance claims, 40 columns (39 data columns and 1 empty), about 261 KB |
| Author | Aqqad, A. (2023), Mendeley Data |
| Link | https://data.mendeley.com/datasets/992mh7dk9y/2 (DOI 10.17632/992mh7dk9y.2) |
| Licence | CC BY 4.0 |
| Dataset card | [data/dataset_card.md](data/dataset_card.md) (17 quality checks with counts) |
| Raw file | `data/raw/insurance_claims.csv` (never edited) |

## 4. Business process (Phase I)
Motor accident claim registration, assessment and settlement, modelled in **draw.io** with swimlanes (policyholder, Claims Officer, ClaimGuard system, Assessor, Claims Manager, Finance Officer).
- Published diagram: https://viewer.diagrams.net/?tags=%7B%7D&lightbox=1&highlight=0000ff&edit=_blank&layers=1&nav=1&title=ClaimGuard_Process.drawio&dark=auto#Uhttps%3A%2F%2Fdrive.google.com%2Fuc%3Fid%3D1ofCL-Lxxh2cw6JgDhZDgW-t6pSHfBKPK%26export%3Ddownload
- PDF and explanation: [docs/business_process/](docs/business_process/)

## 5. Database design (Phase II and IV)
![ERD](docs/design/erd.png)

- ERD: [docs/design/erd.png](docs/design/erd.png) (source [erd.dot](docs/design/erd.dot))
- Data dictionary with data types, constraints and the reason for every column: [docs/design/data_dictionary.md](docs/design/data_dictionary.md)
- Normalisation from the raw file to 3NF: [docs/design/normalization.md](docs/design/normalization.md)
- 11 tables: OCCUPATION, HOBBY, AUTO_MAKE, AUTO_MODEL, VEHICLE, INSURED, POLICY, INCIDENT, CLAIM, CLAIM_PAYMENT, AUDIT_LOG, plus HOLIDAYS (Phase VI).
- Every constraint is named (`pk_`, `fk_`, `uq_`, `ck_`, `nn_`), ENABLED and VALIDATED. Delete rules: ON DELETE CASCADE (`fk_claim_incident`), ON DELETE SET NULL (`fk_insured_hobby`), NO ACTION on the others.

## 6. How to run (every script, in order)
Connect with SQL Developer and press **F5** (Run Script) for each file. Connection names used: `cdb_sys` (SYS as SYSDBA, container), `anselme_admin_pdb` (user `anselme_admin`, service name `wed_29558_anselme_claim_db`).

| # | Phase | Script (path) | Connection | What it does |
|---|---|---|---|---|
| 1 | III | `database/setup/01_create_pdb.sql` | cdb_sys | Create, open and save the state of the PDB |
| 2 | III | `database/setup/02_create_user.sql` | cdb_sys | Create `anselme_admin` with the DBA role |
| 3 | III | `database/setup/03_tablespaces.sql` | anselme_admin_pdb | Three tablespaces and the user's defaults |
| 4 | III | `database/setup/04_archive_log.sql` | cdb_sys | Check archive mode, explain, enable ARCHIVELOG (laptop only) |
| 5 | III | `database/setup/05_verify.sql` | anselme_admin_pdb | Verification queries |
| 6 | IV | `database/setup/ddll/01_create_tables.sql`, `02_constraints.sql`, `03_indexes.sql`, `04_views.sql` | anselme_admin_pdb | Tables, constraints, indexes, views |
| 7 | IV | `database/setup/dml/05_staging_load.sql`, then import `data/raw/insurance_claims.csv` (SQL Developer Import Data), `05b_staging_checks.sql` | anselme_admin_pdb | All-text staging table (1,000 rows) |
| 8 | IV | `database/setup/dml/06_clean.sql`, `07_load_tables.sql` | anselme_admin_pdb | Clean (with counts), load the tables parents first |
| 9 | IV | `database/setup/tests/08_constraint_tests.sql`, `09_cascade_tests.sql`, `10_validation.sql`; `queries/11_joins.sql`, `12_group_by.sql`, `13_subqueries.sql` | anselme_admin_pdb | Constraint, delete-rule and validation tests; test queries |
| 10 | V | `plsql/package/` (specification first), `plsql/functions/`, `plsql/procedures/`, then `plsql/package/11_pkg_claim_body.sql` last | anselme_admin_pdb | Package spec, 4 functions, 5 procedures, package body |
| 11 | V | `plsql/analytics/` (4 window-function queries), `plsql/00_compile_check.sql` | anselme_admin_pdb | Analyses; all objects VALID |
| 12 | V | `tests/18_test_functions.sql`, `19_test_procedures.sql`, `20_test_package.sql`, `21_test_transaction_rollback.sql` | anselme_admin_pdb | Normal, edge and invalid tests; rollback proof |
| 13 | VI | `plsql/triggers/12_holidays_and_audit_tables.sql` to `19_sql_injection_objects.sql` (in number order) | anselme_admin_pdb | Holidays, calendar package, audit procedures, 7 triggers, roles and users, SQL-injection objects |
| 14 | VI | `tests/22_test_calendar_rule.sql`, `23_test_sql_injection.sql`, `26_phase6_demo.sql` | anselme_admin_pdb | Rule, injection and demo tests |
| 15 | VI | `tests/24_test_privileges_officer1.sql` / `25_test_privileges_auditor1.sql` | `officer1_pdb` / `auditor1_pdb` | Access-control tests |
| 16 | VI | `trace/tx1_bulk_trace.sql`, `trace/tx2_rowbyrow_trace.sql` (+ TKPROF outputs), `queries/15_audit_log_queries.sql` | anselme_admin_pdb | SQL Trace, TKPROF, audit queries; report in `docs/phase6_report.pdf` |
| 17 | VII | `innovation/` (see [innovation/README.md](innovation/README.md)) | `officer1`, `auditor1` | The web app |

Note: from step 13 on, changes to the claim tables are denied on weekdays. To run earlier test scripts on a weekday, first run `EXEC pkg_calendar.set_test_date(DATE '2026-12-12');` (a Saturday) in the same session.

## 7. PL/SQL, triggers and security (summary)
**Procedures (Phase V).** `pr_register_claim` (incident and claim as one unit, only if the policy is active; OUT parameters for the new IDs), `pr_assess_claim`, `pr_decide_claim`, `pr_record_payment` (IN OUT amount; pays at most the balance owed), `pr_close_claim`. None commits: the caller decides (SAVEPOINT inside).
**Functions.** `fn_claim_total` (calculate), `fn_is_policy_active` (validate), `fn_policy_cover` (look up), `fn_claim_balance` (calculate what is still owed).
**Package `pkg_claim`.** Constants and exceptions in the specification, the bulk procedure `auto_assess_small_claims` (explicit cursor, BULK COLLECT with LIMIT, FORALL), the count function `f_count_by_status`, and a private status check hidden from other users.
**Window functions** (`plsql/analytics/`): RANK (largest claims per incident type), LAG (month-over-month), running total, NTILE (premium groups).
**Exceptions and transactions.** Every subprogram has predefined and user-defined exceptions (codes -20001 and up) with clear messages; SAVEPOINT, COMMIT and ROLLBACK are proven by a rollback test.
**Triggers (Phase VI).** Six table triggers refuse INSERT, UPDATE and DELETE on weekdays and public holidays (`trg_claim_calendar_rule` is a compound trigger; the others are statement-level), and `trg_audit_log_immutable` stops anyone from changing the log. The shared procedure `pr_enforce_calendar_rule` uses the `holidays` table and `fn_day_status`.
**Audit log.** `pr_log_attempt` writes the user, date and time, table, operation, result (ALLOWED or DENIED) and reason in an autonomous transaction, so a denied attempt is kept even though the statement is rolled back.
**Security measures.** (1) Rule enforcement by triggers with a clear message (ORA-20101). (2) Auditing of every attempt. (3) Access control: roles `role_claims_officer`, `role_assessor`, `role_manager`, `role_finance`, `role_auditor`; people change data only through procedures (least privilege). (4) SQL-injection protection: bind variables, a whitelist and `DBMS_ASSERT`; the test shows an attack that leaks the whole table on an unsafe demo procedure and fails on the safe ones. (5) The innovation connects with least-privilege users only.
Details: [plsql/README.md](plsql/README.md) (design answers) and [docs/phase6_report.pdf](docs/phase6_report.pdf).

## 8. Innovation: user interface (Flask)
A small web app connected to my PDB: a claims dashboard and filters (reads `vw_claim_report` as `officer1`), a form that **calls `pr_register_claim`**, and a read-only audit log page (as `auditor1`). It contains no business rule: if a claim is registered on a weekday, the Phase VI trigger denies it and the app shows the Oracle message. I changed the Phase 0 tool from Oracle APEX to Flask because Oracle XE 21c does not include APEX; the option (user interface calling PL/SQL) is the same.
Folder: [innovation/](innovation/) with its [README](innovation/README.md), source files and screenshots.

## 9. Data pipeline, challenges and future work
![Data pipeline](docs/pipeline/data_pipeline.png)

Raw CSV (Mendeley, CC BY 4.0) → quality checks and 3NF design → PDB, user and tablespaces → staging, cleaning and loading → procedures, functions, package and analytics → triggers, roles and audit log → Flask app → claims dashboard, registered or denied claims, audit rows.
data pipeline link: https://viewer.diagrams.net/?tags=%7B%7D&lightbox=1&viewer-ui=modern&highlight=0000ff&edit=_blank&layers=1&nav=1&title=data_pipeline.drawio&dark=auto#R7Vttc9o4EP41zDQfkrFsDOQj5qXtXZKmoddOP3WErRgdssTJcgj99SdZks1bCQkM8YyZyUysR9LuWtp9Fq2g4fWS50dMUMMbNJxuw3XUn9eLMIw5TGSDwkR29huuew9jdAnkg0RxpLFR6v3T/TUOPt31MPzi/Zo9ia9qxLI0KzN5/sjhbHLLIkQkEj1rEW1wrWVGCw34fkcDMbdqQAmM8G9jD3AMmuEIpSsDBWNE4NkqGDJKUShWMMg5m68Oe2RkVetMvvcGMAoh2UR/4EhMNNrxnRL/hHA8sZqBY3oSaAcbIJ3AiM2XoM1ltIvJGRN/7C5XvIcIWdouo6fhDl8/t3hNjqg4XNxdpxO05n//lbLPT9dJa+Bd9+llUwtE0caKl0oNlLKMh2iHLDtOLOxGKbEj02RcTFjMKCSDEg04y2iElIVAtsoxN4zNDPgvEmJhnBBmgkloIhJielPB2RT1GGE81+l1utfNbqvosQ4Crlxfgo+MCiMLANNemux3W25rIPEIPcKMiBs4RiSA4TTODbUjtYMGRPXewyjCNJaoWvhmrhhyq6Qj24hGXeX1sjkmLJx+m2Cq4SEm9j1ky0xpy5YJKshjJHasuKfHPUGSmRXf5cMb5IBYggRfyDZHBAr8tOoD0IRpXIzb1/fkGON+x/HSHU5ZOlvpSlJwMJ9ggUYzmHvsXNLgC25z3Q86Q3fTbdZ8xtv0GRCAoav2XbI6WcIHg2FzOCw2c2WTWkS+RjCWD7HIR2gArwOZBcBVHwpYRqHplwudrc+R2IYciW0oi/DTOvQKg4opfIuuY9qEV3a59V/GcrVFTF6GesmVlwkOaWq9JMgzUNFHVEK4jCCffuDx+IPbbrjSTx0PmP+tC/2QdzqmV+YO++BfXGirjAXWzlsZuYggFUW90XeJwkT5Gh2nsxcWYO+X3VTaUzYFPxXhXDnaQmWooxKd8/Dlx2jn9uxjydaJW8YdguZhgbhAz0sx/Qb2miwne5vr5+UnA+AZzOhpmuZitVkdvmsdMSt756x84qzs1yQrezXJykU2c6/kjK8ZJFgsNOnKYxCO6QuZb1eW+5ymmTxK6RR0N3zZhtfq2s7ES9DgoW/eBYcCyyhXLlUtvi4OnpUl7M4RCds/E/aJCbtdE8L260bYniJsdXAaw/SlM9Mulr5Vm3vfDzRRwijB9B2Y2st9eUxQqvYjrRpLe52qszRwj0jT7TNNn5imAagJT7frxtNNxdM3DOau9XaaHgkY5xIUS4cEQbok74REjamMW8vVVaNp316TVJemj3opcb6VODlP1+Zaoi73EgUt+oqogyzFFKWS2RzCYhwewNj3nIUoyrgtgch1mSov3pdp55iq+1vXecxoXr0o6FZ+RqaNbcV0tUqXc0OaygfG+fXzliL760U1HWenpK1FdS1+L3ifK5u339DsmeiqmshcO6dCBHHMQj44V/JPnsnqUsoHtavlt1Qme8iIzTwwi7A4IJN94ziOEVdJERKictIwQu9RJTIvIlNz1Qh7vUBURcI+ZiEfnCv5JyfsupTyQe1q+W1F2EMC06naiNnsAK7+jtHcnDfs+eNdiTquGlOvX7hWkalrVyTt5AGAZS7I6SmVbJweEAR9mE7GDPLIlkshTtJ3DAOOZjLbVS0SPPf0gZCP+cPXzc38pe/1r/6MIF83/UsC3WEmlL84+B8=

### Challenges and how I solved them
| Challenge | How I solved it |
|---|---|
| The CSV marks missing values with `?` (881 cells) and uses the word `None` as a real value | Checked the meaning: `?` in `collision_type` always belongs to theft or parked car, so it became NULL; `None` in `authorities_contacted` stayed a value; a CHECK rule links collision type to incident type |
| Misspelled car brands (`Accura`, `Suburu`) and a negative umbrella limit | Corrected in the cleaning script with a counted log; the data card lists the counts |
| `policy_csl` holds two numbers (`250/500`); `total_claim_amount` repeats other columns | Split into two columns (1NF); dropped the total and calculate it with `fn_claim_total` (3NF) |
| `ON DELETE SET NULL` needs a nullable column | `insured.hobby_id` became optional and the data dictionary says why |
| My first test scripts used fixed IDs (1, 2) that did not exist, so the foreign keys failed with ORA-02291 | Rewrote the tests to look up real IDs (`MIN(...)`), then re-ran them |
| A privilege test seemed to pass but ran as the owner (the trigger message appeared instead of ORA-01031) | Compared the error messages, found the wrong connection, re-ran as `auditor1`; both layers of protection are shown |
| The weekday rule blocked later test scripts | Added `pkg_calendar.set_test_date` for the test session only |
| Oracle XE has no APEX | Used Flask with the Oracle driver for the same user-interface goal |
| Running a creation script twice gives ORA-00955 | Added a re-run helper and documented that creation scripts run once |

### Future work
- Add Oracle APEX or REST (ORDS) screens for assessors, managers and finance, with real user login.
- Nightly job (`DBMS_SCHEDULER`) that e-mails a manager the claims flagged as fraud and the claims waiting too long (the Rwanda insurance strategy aims at settlement under 30 days).
- A fraud score from analytic SQL or Oracle Machine Learning, to rank which flagged claims to review first.
- Fill the policy `expiry_date` and renewals; add the Eid holidays when they are announced; store amounts in RWF.
- Use Oracle unified auditing, password profiles and partitioning of the audit log for a production system.

## 10. Repository structure
```
README.md   data/ (raw, dataset_card.md)   docs/ (research, proposal, business_process, design, pipeline, presentation, phase6_report.pdf)
database/ (setup, ddl, dml, tests)   plsql/ (procedures, functions, package, analytics, triggers)
queries/   tests/   trace/   innovation/   screenshots/
```
Every script starts with a comment header (name, student ID, group, project). No passwords are stored in the repository.

## 11. References (APA)
Aqqad, A. (2023). *insurance_claims* (Version 2) [Data set]. Mendeley Data. https://doi.org/10.17632/992mh7dk9y.2

Dondapati, H. (2025, November 29). Fraud detection in auto insurance claims using advanced machine learning models. *The National High School Journal of Science*. https://nhsjs.com/2025/fraud-detection-in-auto-insurance-claims-using-advanced-machine-learning-models/

Guidewire Software. (n.d.). *ClaimCenter claims management software*. https://guidewire.com/products/claimcenter-claims-management-software

Mwiza, S. (2026, March 13). Rwanda: National Insurance Strategy expected to expand coverage, build trust. *The New Times*. https://allafrica.com/stories/202603130547.html

Oracle. (n.d.). *Oracle Database PL/SQL language reference, 19c: PL/SQL triggers*. https://docs.oracle.com/en/database/oracle/oracle-database/19/lnpls/plsql-triggers.html

Oracle. (n.d.). *python-oracledb documentation*. https://python-oracledb.readthedocs.io/

Pallets. (n.d.). *Flask documentation*. https://flask.palletsprojects.com/

Prabhakaran, S. (2025). The role of automation in insurance: Improving policy and claim management systems. *Journal of Computer Science and Technology Studies, 7*(6), 264-270. https://al-kindipublisher.com/index.php/jcsts/article/download/9962/8668/27561
