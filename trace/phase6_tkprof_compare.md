# SolarPay Phase VI: SQL Trace and TKPROF Comparison

**Project:** SolarPay - PAYG Solar Energy Management System  
**Student:** Sugira Armel Davy  
**Student ID:** 20251SEN076  
**Group:** B  
**Course:** INSY 8311 - Database Development with PL/SQL  
**Database / PDB:** Oracle Database 21c (`B_20251SEN076_DAVY_SP_DB`)  
**Schema:** `DAVY_ADMIN`  
**Trace date:** 11 December 2026

---

## 1. Method

Both transactions ran in one SQL*Plus session against `CONSUMPTION_RECORDS` while the date rule allowed changes (simulated Saturday 12-DEC-2026, set with `pkg_audit_ctx.prc_simulate_date`).

```sql
ALTER SESSION SET tracefile_identifier = 'solarpay_tx1';
ALTER SESSION SET sql_trace = TRUE;
-- transaction
ALTER SESSION SET sql_trace = FALSE;
```

The trace files come from the diagnostic directory:

```text
C:\ORACLE21\diag\rdbms\orcl\orcl\trace\orcl_ora_35172_solarpay_tx1.trc
C:\ORACLE21\diag\rdbms\orcl\orcl\trace\orcl_ora_35172_solarpay_tx2.trc
```

Both were formatted with:

```bash
tkprof <trace>.trc trace/phase6_tx1_trace.txt sys=no sort=exeela print=10
tkprof <trace>.trc trace/phase6_tx2_trace.txt sys=no sort=exeela print=10
```

| # | Transaction |
|---|---|
| 1 | One `INSERT` of one row, with a literal `VALUES` list. |
| 2 | A `FOR i IN 1..1000` loop that builds the `INSERT` text with string concatenation and runs it with `EXECUTE IMMEDIATE`. Each row has a different SQL text, so no statement is reused. |

Both transactions fire the compound guard trigger, which writes one `AUDIT_LOG` row per accepted row in `AFTER STATEMENT` (recursive SQL).

---

## 2. Overall totals (non-recursive statements)

| Call | TX1 count | TX1 CPU | TX2 count | TX2 CPU |
|---|---|---|---|---|
| Parse | 2 | 0.00 s | 2 | 0.00 s |
| Execute | 2 | 0.00 s | 2 | 0.61 s |
| Fetch | 0 | 0.00 s | 0 | 0.00 s |
| **Total** | **4** | **0.00 s** | **4** | **0.61 s** |

The outer call counts hide the work: the `INSERT` statements run inside PL/SQL and dynamic SQL, so they appear as recursive statements.

## 3. Overall totals (recursive statements)

| Call | TX1 count | TX1 CPU | TX2 count | TX2 CPU |
|---|---|---|---|---|
| Parse | 6 | 0.00 s | 1,001 | 2.38 s |
| Execute | 6 | 0.01 s | 1,001 | 0.84 s |
| Fetch | 3 | 0.00 s | 0 | 0.00 s |
| **Total** | **15** | **0.01 s** | **2,002** | **3.22 s** |
| Library cache misses during parse | 1 | | 1,000 | |

Total CPU for the two runs: **0.01 s** (1 row) against **3.22 s** (1,000 rows).

## 4. What the numbers show

1. **Parse cost dominates transaction 2.** 1,001 parses take 2.38 s of CPU, which is 74 % of its 3.22 s total. Each loop builds a new string, so Oracle hard-parses every statement (1,000 library cache misses). The one-row insert in transaction 1 parses once.
2. **Execute cost is small.** 1,001 executes cost 0.84 s, about 0.84 ms per row, including the guard-trigger check and its audit insert.
3. **No physical reads.** `disk` is 0 in both runs because the blocks are in the buffer cache. `current` mode gets rise with the row count because each insert changes a block.
4. **The audit trigger is not the bottleneck.** Its insert uses bind variables (`:B1` to `:B8`), so it parses once and reuses the cursor.

## 5. Change to make

Use bind variables or, better for bulk work, one array operation:

```sql
-- Before: hard parse for every row
EXECUTE IMMEDIATE 'INSERT INTO consumption_records VALUES (' || i || ', ...)';

-- After: one parse, many executes
INSERT INTO consumption_records (consumption_id, system_id, hour_index, consumption_wh)
VALUES (:1, :2, :3, :4);

-- Best for the hourly load: one statement for the whole batch
FORALL i IN 1 .. l_ids.COUNT
    INSERT INTO consumption_records VALUES (l_ids(i), l_sys(i), l_hour(i), l_wh(i));
```

`prc_process_hourly_billing` and `pkg_solarpay_billing` already use `BULK COLLECT` and `FORALL`, so the batch path does not repeat the problem. The comparison also matches the Phase VI security answer: building SQL text with string concatenation is both slow and the source of SQL injection. Bind variables fix both.

## 6. Files

| File | Content |
|---|---|
| `trace/phase6_tx1_trace.txt` | TKPROF output for the one-row insert |
| `trace/phase6_tx2_trace.txt` | TKPROF output for the 1,000-row dynamic insert loop (top 10 statements) |
