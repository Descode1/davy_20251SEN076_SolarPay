# SolarPay Phase V — Recorded Test Results

**Project:** SolarPay - PAYG Solar Energy Management System  
**Student:** Sugira Armel Davy  
**Student ID:** 20251SEN076  
**Group:** B  
**Course:** INSY 8311 - Database Development with PL/SQL  
**Database / PDB:** Oracle Database 21c (`B_20251SEN076_DAVY_SP_DB`)

---

## 1. Compilation Verification (`01_compile_check.sql`)

All 10 Phase V PL/SQL objects compiled with `STATUS = 'VALID'` and `0` rows in `USER_ERRORS`:

| Object Name | Object Type | Status |
|---|---|---|
| `FN_CALC_ENERGY_COST` | `FUNCTION` | `VALID` |
| `FN_GET_ACCOUNT_BALANCE` | `FUNCTION` | `VALID` |
| `FN_GET_SYSTEM_TOTAL_WH` | `FUNCTION` | `VALID` |
| `FN_IS_ACCOUNT_ACTIVE` | `FUNCTION` | `VALID` |
| `PRC_CHARGE_ENERGY_USAGE` | `PROCEDURE` | `VALID` |
| `PRC_PROCESS_HOURLY_BILLING` | `PROCEDURE` | `VALID` |
| `PRC_REGISTER_INSTALLATION` | `PROCEDURE` | `VALID` |
| `PRC_TOP_UP_ACCOUNT` | `PROCEDURE` | `VALID` |
| `PKG_SOLARPAY_BILLING` | `PACKAGE` | `VALID` |
| `PKG_SOLARPAY_BILLING` | `PACKAGE BODY` | `VALID` |

---

## 2. Function Test Results (`02_function_tests.sql`)

| Test ID | Subprogram | Category | Input | Expected Result | Actual Result | Status |
|---|---|---|---|---|---|---|
| `F1` | `fn_calc_energy_cost` | Normal | `10.50` Wh | `5.25` | `5.25` | PASS |
| `F2` | `fn_calc_energy_cost` | Edge | `0` Wh | `0` | `0` | PASS |
| `F3` | `fn_calc_energy_cost` | Edge | `NULL` Wh | `0` | `0` | PASS |
| `F4` | `fn_calc_energy_cost` | Invalid | `-5` Wh | Error `-20010` | `-20010 ORA-20010: Consumption value cannot be negative (-5 Wh).` | PASS |
| `F5` | `fn_is_account_active` | Normal | `account_id = 279` (`ACTIVE`) | `'Y'` | `'Y'` | PASS |
| `F6` | `fn_is_account_active` | Edge | `account_id = 278` (`SUSPENDED`) | `'N'` | `'N'` | PASS |
| `F7` | `fn_is_account_active` | Edge | `account_id = 99999` (missing) | `'N'` | `'N'` | PASS |
| `F8` | `fn_is_account_active` | Invalid | `account_id = NULL` | Error `-20012` | `-20012 ORA-20012: Account ID cannot be NULL when checking account status.` | PASS |
| `F9` | `fn_get_account_balance` | Normal | `account_id = 279` | `642.42` | `642.42` | PASS |
| `F10` | `fn_get_account_balance` | Invalid | `account_id = 99999` | Error `-20001` | `-20001 ORA-20001: Prepaid account ID 99999 was not found.` | PASS |
| `F11` | `fn_get_system_total_wh` | Normal | `system_id = 1` | `> 0` | `1503.56` | PASS |
| `F12` | `fn_get_system_total_wh` | Invalid | `system_id = 99999` | Error `-20001` | `-20001 ORA-20001: Solar system ID 99999 was not found.` | PASS |
| `F13` | `pkg_solarpay_billing` | Normal | `4` Wh / `account_id = 279` | `Cost=2`, `Active='Y'`, `Bal=642.42` | `Cost=2`, `Active=Y`, `Bal=642.42` | PASS |

---

## 3. Procedure, Package, Bulk & Rollback Test Results (`03_procedure_package_tests.sql`)

| Test ID | Subprogram | Category | Input / Scenario | Expected Result | Actual Result | Status |
|---|---|---|---|---|---|---|
| `P1` | `prc_top_up_account` | Normal | Account `279`, `+100.00` (`MOBILE_MONEY`) | Balance `742.42`, `TOP_UP` row inserted | Balance `742.42` (`TX=5001`) | PASS |
| `P2` | `prc_top_up_account` | Edge | Suspended account `278`, `+50.00` (`CASH`) | Balance `50`, status `ACTIVE` | `50 / ACTIVE` | PASS |
| `P3` | `prc_charge_energy_usage` | Edge | Account `278`, `100.00` Wh (`50.00` charge) | Balance `0`, status `SUSPENDED` | `0 / SUSPENDED` | PASS |
| `P4` | `prc_charge_energy_usage` | Edge | Account `279`, `0` Wh | Charged `0`, balance unchanged (`742.42`) | `charged=0, bal=742.42` | PASS |
| `P5` | `prc_top_up_account` | Invalid | Closed account `284`, `+50.00` | Error `-20014` | `-20014` | PASS |
| `P6` | `prc_charge_energy_usage` | Invalid | Account `279`, `5000.00` Wh (`2500.00` > `742.42`) | Error `-20016` | `-20016` | PASS |
| `P7` | `prc_register_installation` | Normal | Customer `1`, System `1`, balance `250.00`, `'SP-TEST-9001'` | Installation + account created atomically | `Inst=501, Acct=501` | PASS |
| `P8` | `prc_register_installation` | Rollback Proof | Customer `1`, System `1`, duplicate `'SP-00001'` | Fails mid-transaction (`-20003`); `INSTALLATIONS` & `PREPAID_ACCOUNTS` unchanged | `Error=-20003`, `Inst before/after=501/501`, `Acct before/after=501/501` | PASS |
| `P9` | `prc_process_hourly_billing` | Bulk Cursor | `hour_index` `1..1`, `BULK COLLECT LIMIT 100` + `FORALL` | Bills active positive readings | `Processed=351, Total Billed=162` | PASS |
| `P10` | `pkg_solarpay_billing` | Normal | Account `281`, top-up `200.00`, charge `20.00` Wh (`10`) | Charged `10`, balance updated | `Charged=10, New Bal=13740.48` | PASS |
| `P11` | `pkg_solarpay_billing.process_hourly_billing` | Invalid | Invalid range `10..5` | Error `-20018` | `-20018` | PASS |

**Dataset Integrity Post-Test (`ROLLBACK`):**
`CUSTOMERS` = `500`, `SOLAR_SYSTEMS` = `500`, `INSTALLATIONS` = `500`, `PREPAID_ACCOUNTS` = `500`, `ACCOUNT_TRANSACTIONS` = `5000`, `CONSUMPTION_RECORDS` = `250000`.

---

## 4. Phase VI Trigger Test Results (`04_trigger_tests.sql`)

Run on Friday 11 December 2026 in `B_20251SEN076_DAVY_SP_DB`. Weekend and holiday cases used the session test hook `pkg_audit_ctx.prc_simulate_date`; `SYSDATE` was not changed.

| Test ID | Scenario | Expected Result | Actual Result | Status |
|---|---|---|---|---|
| `T1` | Rule on 11-DEC-2026 | `WORKDAY`, change blocked | `WORKDAY`, `WEEKDAY (FRI)`, insert not allowed | PASS |
| `T1` | Weekend and holiday detection | `WEEKEND` / `HOLIDAY` | 12 and 13-DEC `WEEKEND`, 25-DEC `HOLIDAY` | PASS |
| `T2` | Upcoming-month window | 01-JAN-2027 resolves | `New Year's Day`; 25-DEC-2026 `NULL`; 02-JAN-2027 `Day after New Year` | PASS |
| `T3a` | Weekday INSERT | `ORA-20021` | `-20021`, row not saved | PASS |
| `T3b` | Weekday UPDATE | `ORA-20021` | `-20021` | PASS |
| `T3c` | Weekday DELETE | `ORA-20021` | `-20021` | PASS |
| `T3d` | Denied rows after rollback | `DENIED` rows stay | 2 -> 5 rows | PASS |
| `T4` | Saturday insert and delete | allowed and audited | row saved (1), removed (0), `ALLOWED` rows 3 -> 5 | PASS |
| `T5` | Christmas Day insert | `ORA-20021` with holiday name | message names `HOLIDAY (Christmas Day)`, `DENIED` row saved | PASS |
| `T6` | Denied 3-row statement | one `DENIED` row, no data | 1 -> 2 rows, 0 test rows saved | PASS |
| `T7` | Allowed 3-row statement | three `ALLOWED` rows | 3 rows saved, 3 -> 6 audit rows, test rows removed | PASS |
| `T8` | Date reset | back to `SYSDATE` | 2026-12-11 FRI | PASS |

## 5. Phase VI Security Test Results (`05_security_tests.sql`)

| Test ID | Scenario | Expected Result | Actual Result | Status |
|---|---|---|---|---|
| `S1a` | `sp_app_user` reads `CUSTOMERS` | 500 rows | 500 rows | PASS |
| `S1b` | `sp_app_user` calls `prc_search_customers('a')` | matches found | 477 matches, first row `1 Vestine Niyomugabo` | PASS |
| `S2a` | Injection text `x' OR '1'='1` | 0 rows | 0 rows of 500 | PASS |
| `S2b` | No row returned | no row | no row | PASS |
| `S2c` | Injection text `' OR 1=1 --` | 0 rows | 0 rows | PASS |
| `S2d` | Table unchanged | 500 rows | 500 rows | PASS |
| `S3a` | `sp_app_user` runs `DELETE` on `CUSTOMERS` | `ORA-01031` | `-1031 insufficient privileges` | PASS |
| `S3b` | `sp_app_user` changes `AUDIT_LOG` | `ORA-01031` | `-1031 insufficient privileges` | PASS |
| `S4a` | `sp_auditor` reads `AUDIT_LOG` | rows visible | 25 rows | PASS |
| `S4b` | `sp_auditor` reads `CUSTOMERS` | denied | `ORA-00942` | PASS |

## 6. Phase VI SQL Trace and TKPROF

| Transaction | Rows | Parse (recursive) | Execute (recursive) | CPU | Library cache misses |
|---|---|---|---|---|---|
| One-row `INSERT` | 1 | 6 | 6 | 0.01 s | 1 |
| 1,000 dynamic `INSERT`s | 1,000 | 1,001 | 1,001 | 3.22 s | 1,000 |

The trace files are in `trace/` and the analysis is in `trace/phase6_tkprof_compare.md`. Parsing is 74 % of the CPU in the 1,000-row loop, so the change is to use bind variables or `FORALL`.
