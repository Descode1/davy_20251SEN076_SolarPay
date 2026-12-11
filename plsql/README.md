# SolarPay Phase V — PL/SQL Design & Architecture

**Project:** SolarPay - PAYG Solar Energy Management System  
**Student:** Sugira Armel Davy  
**Student ID:** 20251SEN076  
**Group:** B  
**Course:** INSY 8311 - Database Development with PL/SQL  
**Database:** Oracle Database 21c (`B_20251SEN076_DAVY_SP_DB`)

---

## 1. Business Logic & Why It Lives in the Database

| Object | Type | Business Problem Solved |
|---|---|---|
| `fn_calc_energy_cost` | Function | Converts watt-hour (`Wh`) consumption into a monetary energy charge using a standardized tariff rate so billing math is identical across batch jobs, triggers, and dashboards. |
| `fn_is_account_active` | Function | Validates whether a prepaid account exists and is `ACTIVE` before permitting energy charges or service consumption. |
| `fn_get_account_balance` | Function | Provides a single consistent lookup for an account's `current_balance` with explicit missing-account error handling. |
| `fn_get_system_total_wh` | Function | Aggregates measured hourly consumption for a solar system while safely distinguishing missing (`NULL`) readings from `0`. |
| `prc_top_up_account` | Procedure | Processes prepaid top-ups: validates amount and account status, logs a `TOP_UP` row in `account_transactions`, updates `prepaid_accounts.current_balance`, and automatically reactivates `SUSPENDED` accounts once balance exceeds zero. |
| `prc_charge_energy_usage` | Procedure | Deducts calculated energy charges from `prepaid_accounts`, logs an `ENERGY_CHARGE` transaction, and automatically moves an account to `SUSPENDED` when balance reaches `0`. |
| `prc_register_installation` | Procedure | Onboards a solar installation and creates its linked `prepaid_accounts` record (plus an optional opening top-up) as one atomic unit so no installation is left without billing setup. |
| `prc_process_hourly_billing` | Procedure | Performs bulk periodic billing across many consumption readings using an explicit cursor, `BULK COLLECT ... LIMIT`, and `FORALL`, avoiding slow row-by-row context switching. |
| `pkg_solarpay_billing` | Package | Groups SolarPay's billing constants, custom exceptions, calculation/lookup functions, and transactional procedures behind one public API while hiding internal ID-generation and account-locking helpers in the package body. |

**Why this logic belongs in the database rather than the application:**
1. **Single source of truth:** Multiple clients (Oracle APEX operations dashboard, batch billing scripts, mobile-money payment webhooks) all enforce the exact same balance rules, status transitions (`ACTIVE` ↔ `SUSPENDED`), and tariff calculations.
2. **Data integrity near the data:** Balance updates and transaction inserts must never diverge; database-side `SAVEPOINT`/`ROLLBACK` and row locks (`FOR UPDATE`) protect against race conditions and partial writes.
3. **Performance:** Bulk operations (`BULK COLLECT` + `FORALL`) execute directly inside the database engine without shipping tens of thousands of rows over the network.

---

## 2. Resilience to Future Column Type or Size Changes

Every variable, parameter, and record structure in our PL/SQL code uses **`%TYPE`** and **`%ROWTYPE`** anchored directly to the Phase IV physical tables instead of hardcoded sizes like `NUMBER(12,2)` or `VARCHAR2(20)`:
- Procedure/function parameters: `p_account_id IN prepaid_accounts.account_id%TYPE`, `p_amount IN account_transactions.amount%TYPE`, `p_status OUT prepaid_accounts.account_status%TYPE`.
- Local variables and bulk collections: `TYPE t_account_id_tab IS TABLE OF prepaid_accounts.account_id%TYPE INDEX BY PLS_INTEGER;`, `l_account_rec prepaid_accounts%ROWTYPE;`.
- If `account_number` expands from `VARCHAR2(30)` to `VARCHAR2(50)` or `current_balance` changes precision, Oracle automatically invalidates and cleanly recompiles the anchored PL/SQL objects on next execution without manual code rewrites.

---

## 3. Avoiding Hardcoded Business Values

Values that may change over time—such as energy tariffs, minimum top-up thresholds, and bulk fetch sizes—are centralized as **named constants** in `pkg_solarpay_billing` (and standalone subprogram headers) rather than embedded as magic literals inside SQL statements:
- `c_rate_per_wh CONSTANT NUMBER(10,4) := 0.05;` (equivalent to 50.00 per kWh; easily updated in one declaration).
- `c_min_topup_amount CONSTANT account_transactions.amount%TYPE := 1.00;`
- `c_bulk_limit CONSTANT PLS_INTEGER := 100;`
- Allowed status/type literals (`'ACTIVE'`, `'SUSPENDED'`, `'CLOSED'`, `'TOP_UP'`, `'ENERGY_CHARGE'`) are declared as named constants so status names are never mistyped across subprograms.

---

## 4. Oracle Errors & User-Friendly Messages

| Oracle / System Error | Where It Can Occur | User-Friendly Message Returned (`RAISE_APPLICATION_ERROR`) |
|---|---|---|
| `NO_DATA_FOUND` | Looking up `account_id`, `customer_id`, or `system_id` | `-20001`: Account/customer/system ID does not exist in SolarPay. |
| `TOO_MANY_ROWS` | Unexpected multi-row lookup | `-20002`: Multiple matching records found; contact administrator. |
| `DUP_VAL_ON_INDEX` (`ORA-00001`) | Duplicate `payment_reference` or `installation_id` account | `-20003`: Duplicate payment reference or account already exists for this installation. |
| `ORA-02290` (CHECK violation) | Negative balance, non-positive amount, invalid status | Caught early by custom exceptions (`e_invalid_amount`, `e_insufficient_balance`, `e_account_closed`) with `-20010` to `-20014` clear explanations. |
| `ORA-02291` (FK violation) | Invalid `customer_id` or `system_id` during registration | `-20015`: Referenced customer or solar system does not exist. |
| `VALUE_ERROR` / `ZERO_DIVIDE` | Invalid numeric input or arithmetic issue | `-20099`: Unexpected billing calculation error with `SQLERRM` detail logged/returned. |

Every subprogram includes an `EXCEPTION` block that logs/rolls back partial changes to a `SAVEPOINT` before re-raising a clean, domain-specific error message.

---

## 5. Transaction Control & Where `COMMIT` Belongs

- **Inside reusable procedures (`prc_top_up_account`, `prc_charge_energy_usage`, `prc_register_installation`, package procedures):** We do **NOT** issue `COMMIT` inside the procedure body. Instead, each procedure establishes a `SAVEPOINT` at entry and executes `ROLLBACK TO <savepoint>` if any step fails.
- **Why:** Leaving `COMMIT` to the caller allows multiple procedures to be composed into a larger atomic business workflow—and allows test suites to execute real mutations and `ROLLBACK` cleanly without polluting production data.
- **Bulk batch exception (`prc_process_hourly_billing`):** Supports an optional `p_commit IN BOOLEAN DEFAULT FALSE` parameter (defaulting to caller-controlled transaction boundaries while allowing scheduled batch jobs to commit explicitly when intended).

---

## 6. Window-Function Analytics & Business Decisions

| Script (`plsql/analytics/`) | Window Function(s) | Business Question & Actionable Decision |
|---|---|---|
| `01_system_consumption_ranking.sql` | `RANK()`, `DENSE_RANK()` | *Which solar systems consume the most total energy?* Helps operations prioritize high-demand systems for battery/panel capacity upgrades. |
| `02_running_account_balance.sql` | `SUM(...) OVER (PARTITION BY account_id ORDER BY transaction_date, transaction_id)` | *How does each prepaid account's net credit balance evolve over time?* Enables transparent customer statements and anomaly auditing. |
| `03_hourly_consumption_delta.sql` | `LAG(consumption_wh) OVER (PARTITION BY system_id ORDER BY hour_index)` | *Which hours show sudden consumption spikes or drops compared to the prior hour?* Helps technicians detect equipment faults, tampering, or shading issues. |
| `04_customer_topup_quartiles.sql` | `NTILE(4)`, `PERCENT_RANK()` | *How do customers segment into spending tiers?* Guides marketing and credit-limit decisions (e.g., loyalty bonuses for top quartile, flexible plans for lower quartiles). |

---

## 7. Proving Clean Compilation

After running every function, procedure, and package script, compilation status is verified against Oracle's data dictionary:
- `SELECT object_name, object_type, status FROM user_objects WHERE object_type IN ('FUNCTION', 'PROCEDURE', 'PACKAGE', 'PACKAGE BODY') ORDER BY object_type, object_name;` — every object must show `STATUS = 'VALID'`.
- `SELECT name, type, line, position, text FROM user_errors ORDER BY name, sequence;` — must return **`0` rows**.

---

## 8. Naming Convention

Consistent naming prevents identifier collisions with SQL column names (which would cause subtle bugs in `WHERE` clauses) and makes code self-documenting:

| Element | Prefix / Pattern | Example |
|---|---|---|
| Package | `pkg_<domain>` | `pkg_solarpay_billing` |
| Procedure | `prc_<action>` | `prc_top_up_account` |
| Function | `fn_<action>` | `fn_calc_energy_cost` |
| Explicit cursor | `cur_<target>` | `cur_hourly_consumption` |
| User-defined exception | `e_<condition>` | `e_insufficient_balance` |
| Parameter | `p_<name>` | `p_account_id`, `p_new_balance` |
| Local variable | `l_<name>` | `l_current_balance`, `l_tx_id` |
| Constant | `c_<name>` | `c_rate_per_wh`, `c_bulk_limit` |
| Collection / Record type | `t_<name>` | `t_tx_tab` |
