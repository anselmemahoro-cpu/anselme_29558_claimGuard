
# ClaimGuard: PL/SQL design (Phase V)

**Student:** NIYIMBONERA Mahoro Anselme, ID 29558 | **Group:** wed | **Course:** INSY 8311 | **Database:** `wed_29558_anselme_claim_db`, user `anselme_admin`

This file answers the design questions before the code is written. The code follows these answers.

## What is built

| Object | Type | What it does | Parameters |
|---|---|---|---|
| `pr_register_claim` | Procedure | Records an incident and its claim as one unit, if the policy was active on the incident date | IN: policy, date, type, collision, severity, authorities, state, city, location, hour, three claim amounts. OUT: new incident ID, new claim ID |
| `pr_assess_claim` | Procedure | The assessor sets the assessed amount; the claim becomes ASSESSED | IN: claim ID, assessed amount |
| `pr_decide_claim` | Procedure | The manager approves or rejects with a reason | IN: claim ID, approve (Y/N), reason |
| `pr_record_payment` | Procedure | The finance officer pays an approved claim; the claim becomes PAID when nothing is owed | IN: claim ID, method. **IN OUT**: amount (empty in = pay the full balance; amount paid out). OUT: payment ID |
| `pr_close_claim` | Procedure | Closes a PAID or REJECTED claim | IN: claim ID |
| `fn_claim_total` | Function (calculate) | Injury + property + vehicle claim | IN: claim ID |
| `fn_is_policy_active` | Function (validate) | Y or N: was the policy active on a date | IN: policy number, date |
| `fn_policy_cover` | Function (look up) | The most the policy pays for one accident | IN: policy number |
| `fn_claim_balance` | Function (calculate) | What is still owed on a claim | IN: claim ID |
| `pkg_claim` | Package | Constants, exceptions, the public bulk procedure `auto_assess_small_claims` (explicit cursor, BULK COLLECT, FORALL), the public function `f_count_by_status`, and the private function `is_valid_status` | see code |

Claim stages: REGISTERED, ASSESSED, APPROVED or REJECTED, then PAID, then CLOSED (a rejected claim goes straight to CLOSED).

## Run order

| Order | Script | Folder |
|---|---|---|
| 1 | `01_pkg_claim_spec.sql` | `packages/` |
| 2 to 5 | `02_fn_claim_total.sql` to `05_fn_claim_balance.sql` | `functions/` |
| 6 to 10 | `06_pr_register_claim.sql` to `10_pr_close_claim.sql` | `procedures/` |
| 11 | `11_pkg_claim_body.sql` | `packages/` |
| then | `00_compile_check.sql`, then the scripts in `analytics/` and `tests/` | |

The package specification comes first because the functions and procedures use its constants. The package body comes last because it calls the procedures and functions.

## Design questions

### 1. Which business problem does each procedure and function solve, and why should the logic live in the database?

| Subprogram | Business problem |
|---|---|
| `pr_register_claim` | A claim on an expired policy must never be accepted, and the incident and its claim must be created together or not at all |
| `pr_assess_claim` | An assessor's amount must be recorded only for a registered claim, and never above what was claimed or what the policy covers |
| `pr_decide_claim` | A decision can only be taken after an assessment, and a rejection must always have a reason |
| `pr_record_payment` | A claim must never be paid twice or above what is owed, and the claim status must change in step with the payment |
| `pr_close_claim` | Only finished claims (paid or rejected) can be closed |
| `fn_claim_total` | The total of a claim is not stored (Phase II), so one function calculates it everywhere in the same way |
| `fn_is_policy_active` | One definition of "active policy" used by every check |
| `fn_policy_cover` | One lookup of the cover, including the thousands multiplier |
| `fn_claim_balance` | One calculation of what is still owed |
| `pkg_claim.auto_assess_small_claims` | Small claims (up to 5,000) do not need a human assessor, and processing them in bulk saves the assessor's time |

The rules live in the database because several programs (the Oracle APEX app, batch jobs, reports and SQL Developer) will use the same claims. If the rule were only in the application, another program could bypass it and the data would become inconsistent. In the database the rule is written once and enforced for everyone.

### 2. How will the code keep working if the data type or size of a column changes?

Every parameter and variable that holds a column value is anchored to that column with `%TYPE` (for example `p_claim_id IN claim.claim_id%TYPE`). If a column changes from `NUMBER(10)` to `NUMBER(12)` or `VARCHAR2(10)` to `VARCHAR2(20)`, the code adapts when it is recompiled and nothing is edited by hand. Collections in the bulk procedure use `%TYPE` too. No code uses `SELECT *`, so adding a column cannot shift values into the wrong variables.

### 3. Which values might change in the future, and how are they kept out of the code?

They are named constants in the package specification `pkg_claim`:
- `c_cover_multiplier` (1000): the cover values in the data are in thousands
- `c_small_claim_limit` (5000): the limit for automatic assessment, also passed as a parameter with a default
- `c_batch_size` (100): rows per bulk batch
- the six claim stages (`c_status_registered`, ...)
- the error codes (`c_err_policy_inactive`, ...)

To change a limit, one constant is edited and the package is recompiled.

### 4. Which Oracle errors can each subprogram raise, and how are they turned into messages a user understands?

| Oracle error | Where it can happen | Message the user sees |
|---|---|---|
| `NO_DATA_FOUND` | Every lookup by claim or policy number | -20004: "Claim 123 does not exist." |
| `DUP_VAL_ON_INDEX` (ORA-00001) | `pr_register_claim`: same policy and date twice | -20006: "An incident for policy X on that date already exists." |
| ORA-02290 (check constraint), mapped to the user-defined exception `e_check_violated` | Inserts and updates | -20005: "A value breaks a rule of the database" |
| ORA-02291 (parent key not found), mapped to `e_parent_missing` | `pr_register_claim`: unknown policy | -20004: "Policy X does not exist." |
| ORA-00054 (row is locked), mapped to `e_locked` | Procedures that use `FOR UPDATE NOWAIT` | -20008: "Another user is changing this claim. Try again." |
| Business-rule failures (my own) | Inactive policy -20001, wrong stage -20002, bad or too large amount -20003, missing input -20005 | A plain sentence that names the policy or claim and the rule |

Every subprogram has an `EXCEPTION` section. Unknown errors are never hidden: the procedure rolls back to its savepoint and re-raises the original error.

### 5. Where should each COMMIT happen?

**In the calling program, never inside the procedures.** One screen in the application may call several procedures as one unit of work (for example registering a claim and then assessing it), and only the caller knows when the unit is complete. If a procedure committed, an error in a later step could not undo the earlier ones. The procedures use `SAVEPOINT` and `ROLLBACK TO` to undo only their own work when they fail. The test scripts act as the caller and issue the `COMMIT` or `ROLLBACK`.

### 6. What does each window-function result tell the business, and what decision could someone make?

| Analysis (`analytics/`) | Function | What it tells the business | Decision |
|---|---|---|---|
| Largest 3 claims per incident type | `RANK() OVER (PARTITION BY ...)` | Which claims are the biggest within each kind of incident | Which claims the manager should review first |
| Monthly claims compared with the previous month | `LAG() OVER (ORDER BY month)` | Whether claim volume and cost are rising or falling | Whether to add assessors or review premiums |
| Running total of the amount claimed per day | `SUM() OVER (ORDER BY day)` | How quickly the claimed amount accumulates | When the reserve for claims must be topped up |
| Policyholders grouped into four premium bands | `NTILE(4) OVER (ORDER BY premium)` | Whether higher premiums go with higher or lower claims | Whether premiums match the risk |

### 7. How will I prove that every object compiled without errors?

Each script ends with `SHOW ERRORS`, and the script `00_compile_check.sql` lists every package, package body, procedure and function with its status, lists the rows of `USER_ERRORS` (expected: none) and counts invalid objects (expected: 0). A screenshot of its output with the PDB name is the proof.

### 8. What naming convention do I use, and why does it matter?

| Item | Convention | Example |
|---|---|---|
| Procedure | `pr_<verb>_<object>` | `pr_register_claim` |
| Function | `fn_<what_it_returns>` | `fn_claim_balance` |
| Package | `pkg_<topic>` | `pkg_claim` |
| Cursor | `cur_<what_it_selects>` | `cur_small_claims` |
| User-defined exception | `e_<problem>` | `e_policy_inactive` |
| Parameter | `p_<column>` | `p_claim_id` |
| Variable | `v_<meaning>` | `v_balance` |
| Constant | `c_<meaning>` | `c_small_claim_limit` |
| Collection type | `t_<meaning>` | `t_claim_ids` |

A convention matters because a reader can tell at once whether a name is a parameter, a local variable or a column, which prevents name clashes (a parameter called `claim_id` would be confused with the column), and because team members can find and understand code faster.

## Testing

Every procedure and function is tested with normal, edge-case and invalid inputs. Each test prints the expected result, the actual result and PASS or FAIL. The scripts are in `tests/` and their screenshots in `screenshots/`.
