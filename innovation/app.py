# ============================================================
# Script   : app.py
# Name     : NIYIMBONERA Mahoro Anselme
# Student  : 29558
# Group    : wed
# Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
# Purpose  : Phase VII innovation (User interface). A small web app that
#            connects to the real Oracle PDB wed_29558_anselme_claim_db.
#            - Claims page : reads the view vw_claim_report (as OFFICER1)
#            - Register    : calls the PL/SQL procedure pr_register_claim (as OFFICER1)
#            - Audit page  : reads audit_log (as AUDITOR1, read-only)
#            The app contains NO business rule. Every rule (active policy,
#            weekday/holiday rule, CHECK constraints) stays in PL/SQL and the
#            database. The app only shows the result or the Oracle message.
# Run as   : python app.py   (see innovation/README.md)
# ============================================================
import datetime
import os
import re

import oracledb
from flask import Flask, redirect, render_template_string, request, url_for

app = Flask(__name__)

# ---- Connection settings come from environment variables (nothing is stored in the code) ----
DSN = os.environ.get("CLAIM_DSN", "localhost:1521/wed_29558_anselme_claim_db")
OWNER = os.environ.get("CLAIM_SCHEMA", "anselme_admin")      # schema that owns the objects


def connect(role):
    """Open a connection with a LEAST-PRIVILEGE user (never the DBA user)."""
    if role == "officer":
        user, pwd = os.environ.get("OFFICER_USER", "officer1"), os.environ.get("OFFICER_PASSWORD")
    else:
        user, pwd = os.environ.get("AUDITOR_USER", "auditor1"), os.environ.get("AUDITOR_PASSWORD")
    if not pwd:
        raise RuntimeError("Set the %s_PASSWORD environment variable first (see README)." % role.upper())
    return oracledb.connect(user=user, password=pwd, dsn=DSN)   # thin mode: no Oracle client needed


def clean_error(exc):
    """Turn an Oracle error into the short message a user can read."""
    text = str(exc)
    lines = [l for l in text.splitlines() if l.strip() and not l.startswith(("ORA-06512", "ORA-04088"))]
    return re.sub(r"\s+", " ", " ".join(lines)).strip()


PAGE = """<!doctype html><html lang="en"><head><meta charset="utf-8">
<title>ClaimGuard</title>
<style>
 body{font-family:Segoe UI,Arial,sans-serif;margin:0;background:#f4f6f5;color:#1f2937}
 header{background:#0f6b54;color:#fff;padding:14px 28px}
 header h1{margin:0;font-size:20px} header small{opacity:.85}
 nav a{color:#fff;margin-right:18px;text-decoration:none;font-weight:600}
 main{padding:22px 28px;max-width:1150px}
 .kpis{display:flex;gap:14px;margin-bottom:18px}
 .kpi{background:#fff;border-radius:8px;padding:12px 18px;box-shadow:0 1px 3px #0002;min-width:150px}
 .kpi b{display:block;font-size:24px;color:#0f6b54}
 table{border-collapse:collapse;width:100%;background:#fff;font-size:13px}
 th{background:#0f6b54;color:#fff;text-align:left;padding:7px} td{padding:6px 7px;border-bottom:1px solid #e5e7eb}
 .flag{color:#b91c1c;font-weight:700} .DENIED{color:#b91c1c;font-weight:700} .ALLOWED{color:#15803d;font-weight:700}
 .ok{background:#dcfce7;border-left:5px solid #15803d;padding:10px;margin-bottom:14px}
 .err{background:#fee2e2;border-left:5px solid #b91c1c;padding:10px;margin-bottom:14px}
 form{background:#fff;padding:16px;border-radius:8px;box-shadow:0 1px 3px #0002;display:grid;grid-template-columns:1fr 1fr;gap:10px 18px}
 label{font-size:12px;font-weight:600;display:block} input,select{width:100%;padding:6px;box-sizing:border-box}
 button{grid-column:1/3;background:#0f6b54;color:#fff;border:0;padding:10px;font-size:15px;border-radius:6px;cursor:pointer}
 .note{font-size:12px;color:#4b5563;margin:6px 0 14px}
</style></head><body>
<header><h1>ClaimGuard <small>Motor Accident Claims and Fraud-Flag System</small></h1>
<nav><a href="{{ url_for('claims') }}">Claims</a><a href="{{ url_for('register') }}">Register a claim</a><a href="{{ url_for('audit') }}">Audit log</a></nav>
<small>PDB: {{ pdb }} &nbsp;|&nbsp; connected as: {{ who }}</small></header>
<main>
{% if ok %}<div class="ok">{{ ok }}</div>{% endif %}
{% if error %}<div class="err">{{ error }}</div>{% endif %}
{{ body|safe }}
</main></body></html>"""


def page(body, who, ok=None, error=None, pdb=""):
    return render_template_string(PAGE, body=body, who=who, ok=ok, error=error, pdb=pdb)


def pdb_name(cur):
    cur.execute("SELECT SYS_CONTEXT('USERENV','CON_NAME') FROM dual")
    return cur.fetchone()[0]


def table_html(headers, rows, classes=None):
    """Build an HTML table. Values are escaped by Flask's markupsafe (no HTML injection)."""
    from markupsafe import escape
    out = "<table><tr>" + "".join("<th>%s</th>" % escape(h) for h in headers) + "</tr>"
    for r in rows:
        out += "<tr>"
        for i, v in enumerate(r):
            cls = classes.get(headers[i]) if classes else None
            cell = "" if v is None else escape(v)
            if cls and v in cls:
                cell = '<span class="%s">%s</span>' % (cls[v], cell)
            out += "<td>%s</td>" % cell
        out += "</tr>"
    return out + "</table>"


@app.route("/")
@app.route("/claims")
def claims():
    status = request.args.get("status", "")
    flagged = request.args.get("flagged", "")
    try:
        with connect("officer") as con:
            cur = con.cursor()
            pdb = pdb_name(cur)
            # Bind variables (:s, :f): user input is never glued into the SQL text.
            cur.execute(f"""SELECT COUNT(*), NVL(SUM(CASE WHEN fraud_flag='Y' THEN 1 ELSE 0 END),0),
                                   NVL(SUM(total_claim),0), NVL(ROUND(AVG(total_claim)),0)
                            FROM {OWNER}.vw_claim_report""")
            n, nflag, total, avg = cur.fetchone()
            cur.execute(f"""SELECT claim_id, policy_number, incident_date, incident_type, severity,
                                   incident_city, make_name, model_name, total_claim, fraud_flag, claim_status
                            FROM {OWNER}.vw_claim_report
                            WHERE (:s IS NULL OR claim_status = :s) AND (:f IS NULL OR fraud_flag = :f)
                            ORDER BY claim_id DESC FETCH FIRST 50 ROWS ONLY""",
                        s=status or None, f=("Y" if flagged else None))
            rows = [(r[0], r[1], r[2].strftime("%Y-%m-%d"), *r[3:]) for r in cur.fetchall()]
        body = ('<div class="kpis"><div class="kpi">Claims<b>%s</b></div><div class="kpi">Flagged as fraud<b>%s</b></div>'
                '<div class="kpi">Total claimed<b>%s</b></div><div class="kpi">Average claim<b>%s</b></div></div>'
                '<form method="get" style="display:flex;gap:12px;align-items:end;margin-bottom:14px">'
                '<div><label>Status</label><select name="status"><option value="">All</option>%s</select></div>'
                '<div><label><input type="checkbox" name="flagged" value="1" %s style="width:auto"> Only flagged</label></div>'
                '<button style="grid-column:auto;padding:7px 18px">Filter</button></form>'
                '<p class="note">Latest 50 claims from the view vw_claim_report.</p>'
                % (f"{n:,}", f"{nflag:,}", f"{total:,.0f}", f"{avg:,.0f}",
                   "".join('<option %s>%s</option>' % ("selected" if s == status else "", s) for s in
                           ["REGISTERED", "ASSESSED", "APPROVED", "REJECTED", "PAID", "CLOSED"]),
                   "checked" if flagged else ""))
        body += table_html(["Claim", "Policy", "Date", "Type", "Severity", "City", "Make", "Model", "Total", "Fraud", "Status"],
                           rows, {"Fraud": {"Y": "flag"}})
        return page(body, "OFFICER1 (read through the view)", pdb=pdb)
    except Exception as exc:                                    # show the problem, never a crash page
        return page("", "not connected", error=clean_error(exc))


FORM = """<form method="post">
<div><label>Policy number</label><input name="policy" value="{{ v.policy }}" required></div>
<div><label>Incident date</label><input type="date" name="date" value="{{ v.date }}" required></div>
<div><label>Incident type</label><select name="type">
 {% for o in ['Single Vehicle Collision','Multi-vehicle Collision','Vehicle Theft','Parked Car'] %}<option {{ 'selected' if o==v.type }}>{{ o }}</option>{% endfor %}</select></div>
<div><label>Collision type (empty for theft or parked car)</label><select name="collision">
 {% for o in ['','Front Collision','Rear Collision','Side Collision'] %}<option {{ 'selected' if o==v.collision }}>{{ o }}</option>{% endfor %}</select></div>
<div><label>Severity</label><select name="severity">
 {% for o in ['Trivial Damage','Minor Damage','Major Damage','Total Loss'] %}<option {{ 'selected' if o==v.severity }}>{{ o }}</option>{% endfor %}</select></div>
<div><label>Authorities contacted</label><select name="authorities">
 {% for o in ['Police','Ambulance','Fire','Other','None'] %}<option {{ 'selected' if o==v.authorities }}>{{ o }}</option>{% endfor %}</select></div>
<div><label>State (2 letters)</label><input name="state" value="{{ v.state }}" maxlength="2" required></div>
<div><label>City</label><input name="city" value="{{ v.city }}" required></div>
<div><label>Location</label><input name="location" value="{{ v.location }}" required></div>
<div><label>Hour (0 to 23)</label><input type="number" name="hour" value="{{ v.hour }}" min="0" max="23" required></div>
<div><label>Injury claim</label><input type="number" step="0.01" name="injury" value="{{ v.injury }}" required></div>
<div><label>Property claim</label><input type="number" step="0.01" name="property" value="{{ v.property }}" required></div>
<div><label>Vehicle claim</label><input type="number" step="0.01" name="vehicle" value="{{ v.vehicle }}" required></div>
<button>Register claim (calls pr_register_claim)</button></form>
<p class="note">The app only sends these values to the procedure. The rules (policy must be active, changes allowed only on weekends that are
not public holidays, CHECK constraints) are enforced by PL/SQL and triggers in the database, so this page cannot bypass them.</p>"""

DEFAULTS = dict(policy="521585", date="2015-02-20", type="Single Vehicle Collision", collision="Side Collision",
                severity="Minor Damage", authorities="Police", state="OH", city="Columbus",
                location="1 Demo Street", hour=14, injury="1000", property="500", vehicle="2000")


@app.route("/register", methods=["GET", "POST"])
def register():
    v = dict(DEFAULTS)
    ok = error = None
    if request.method == "POST":
        v.update({k: request.form.get(k, "") for k in
                  ["policy", "date", "type", "collision", "severity", "authorities", "state", "city",
                   "location", "hour", "injury", "property", "vehicle"]})
        con = None
        try:
            con = connect("officer")
            cur = con.cursor()
            out_incident, out_claim = cur.var(oracledb.NUMBER), cur.var(oracledb.NUMBER)
            cur.callproc(f"{OWNER}.pr_register_claim", [
                int(v["policy"]), datetime.date.fromisoformat(v["date"]), v["type"], v["collision"] or None,
                v["severity"], v["authorities"], v["state"].upper(), v["city"], v["location"], int(v["hour"]),
                float(v["injury"]), float(v["property"]), float(v["vehicle"]), out_incident, out_claim])
            con.commit()                      # the caller commits (design answer 5)
            ok = "Claim %d registered (incident %d)." % (out_claim.getvalue(), out_incident.getvalue())
        except Exception as exc:
            if con:
                con.rollback()
            error = clean_error(exc)          # for example ORA-20101 ... DENIED ... weekday
        finally:
            if con:
                con.close()
    return page(render_template_string(FORM, v=v), "OFFICER1 (calls the procedure only)", ok=ok, error=error)


@app.route("/audit")
def audit():
    try:
        with connect("auditor") as con:
            cur = con.cursor()
            pdb = pdb_name(cur)
            cur.execute(f"""SELECT audit_id, TO_CHAR(changed_at,'YYYY-MM-DD HH24:MI:SS'), changed_by, table_name,
                                   action, result, SUBSTR(reason,1,90)
                            FROM {OWNER}.audit_log ORDER BY audit_id DESC FETCH FIRST 30 ROWS ONLY""")
            rows = cur.fetchall()
            cur.execute(f"""SELECT changed_by, result, COUNT(*) FROM {OWNER}.audit_log
                            GROUP BY changed_by, result ORDER BY changed_by, result""")
            summary = cur.fetchall()
        body = ('<p class="note">Read-only view of audit_log as AUDITOR1. Denied attempts are kept because the audit row is '
                'written in an autonomous transaction.</p>' + table_html(["User", "Result", "Attempts"], summary, {"Result": {"DENIED": "DENIED", "ALLOWED": "ALLOWED"}})
                + "<br>" + table_html(["ID", "When", "User", "Table", "Action", "Result", "Reason"], rows,
                                      {"Result": {"DENIED": "DENIED", "ALLOWED": "ALLOWED"}}))
        return page(body, "AUDITOR1 (read-only)", pdb=pdb)
    except Exception as exc:
        return page("", "not connected", error=clean_error(exc))


if __name__ == "__main__":
    app.run(host="127.0.0.1", port=5000, debug=False)   # local only
