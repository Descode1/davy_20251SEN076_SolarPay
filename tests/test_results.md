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
