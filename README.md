# SolarPay: Pay-As-You-Go Solar Energy Management System

## Identity

| Detail | Value |
|---|---|
| Project title | SolarPay: Pay-As-You-Go Solar Energy Management System |
| Student name | Sugira Armel Davy |
| Student ID | 20251SEN076 |
| Group | B |
| Course | INSY 8311 - Database Development with PL/SQL |
| Instructor | Eric Maniraguha |
| Academic year | 2026-2027, Semester I |
| Oracle Database | Oracle Database 21c |
| Pluggable database (PDB) | `B_20251SEN076_DAVY_SP_DB` |
| Administration user | `DAVY_ADMIN` |
| Repository | https://github.com/Descode1/davy_20251SEN076_SolarPay |

## 1. Problem and objectives

### Problem statement

Off-grid solar providers sell prepaid credit, so every customer needs a correct
balance. When the records live in spreadsheets, the operator learns about a low
balance or a silent meter too late. The customer loses power, and the provider
loses revenue.

**Question:** how can an off-grid solar provider keep prepaid accounts,
consumption and customer records correct, secure and visible in one place?

### Main objective

Build a database-driven system that manages PAYG solar customers, installations,
prepaid accounts, payments and consumption, with the business rules enforced in
PL/SQL and the data visible in one live operations dashboard.

### Specific objectives

1. Model the business in third normal form with six related tables.
2. Load a real public dataset and clean it.
3. Move the business rules into a package, four functions, five procedures and
   triggers.
4. Secure the data with three roles, a login profile and an audit log.
5. Build an operations dashboard with Oracle APEX that reads the live PDB.
6. Test every rule and show the evidence in `tests/` and `screenshots/`.

## 2. Data source

| Item | Value |
|---|---|
| Dataset | Understanding long-term energy use in off-grid solar home systems in sub-Saharan Africa |
| Source | University of Oxford Research Archive, https://ora.ox.ac.uk/objects/uuid:3d8abe24-aebb-4b64-9771-01287089dcae |
| Paper | https://arxiv.org/abs/2502.14630 |
| Licence | CC BY-NC 4.0 (non-commercial use with attribution) |
| Size | 297,284,685 bytes (about 297.3 MB) |
| Raw file | [`data/raw/original_dataset.csv`](data/raw/original_dataset.csv) |
| Dataset card | [`data/raw/dataset_card.md`](data/raw/dataset_card.md) |

The raw file holds 1,000 solar home systems and hourly consumption in Wh. The
project loads a subset: 500 systems, 500 customers, 500 installations, 500
prepaid accounts, 5,000 transactions and 250,000 consumption rows.

## 3. Business process

Tool used in Phase I: **Lucidchart** (swimlane diagram).

- Diagram: [SolarPay BPM diagram in Lucidchart](https://lucid.app/lucidchart/1c854021-168c-43cb-883a-3371c6ae4a82/edit?viewport_loc=-1605%2C-5880%2C4594%2C1981%2Cm-5o7ONTd-nK&invitationId=inv_05016a22-ce8d-46fa-b328-08b803b0858b)
- Local copy: [`docs/business_process/business_process_diagram.pdf`](docs/business_process/business_process_diagram.pdf)
- Explanation: [`docs/business_process/business_process_explanation.pdf`](docs/business_process/business_process_explanation.pdf)

Four lanes: customer, agent, system and database. The customer buys credit, the
agent records the top-up, the system updates the balance, the meter sends
consumption, and the rules charge or suspend the account.

## 4. Database design

![SolarPay ERD](docs/design/erd.png)

- ERD: [`docs/design/erd.png`](docs/design/erd.png)
- Data dictionary: [`docs/design/data_dictionary.md`](docs/design/data_dictionary.md)
- Normalisation: [`docs/design/normalization.md`](docs/design/normalization.md)

Six tables in 3NF: `CUSTOMERS`, `SOLAR_SYSTEMS`, `INSTALLATIONS`,
`PREPAID_ACCOUNTS`, `ACCOUNT_TRANSACTIONS`, `CONSUMPTION_RECORDS`, plus
`HOLIDAYS` and `AUDIT_LOG` for the Phase VI rules. Tablespaces: `SP_DATA`,
`SP_IDX` and `TEMP`.

## 5. How to run

Run the scripts in this order, as `SYS` for the setup steps and as `DAVY_ADMIN`
for the rest. Replace `<your_password>` with your own value.

| Step | Command | What it does |
|---|---|---|
| 1 | `sqlplus / as sysdba @database/setup/01_create_pdb.sql` | creates the PDB `B_20251SEN076_DAVY_SP_DB` |
| 2 | `sqlplus / as sysdba @database/setup/02_create_user.sql` | creates `DAVY_ADMIN` and gives it the PDB DBA role |
| 3 | `sqlplus / as sysdba @database/setup/03_tablespaces.sql` | creates `SP_DATA`, `SP_IDX` and `TEMP` |
| 4 | `sqlplus davy_admin/<your_password>@//localhost:1521/b_20251sen076_davy_sp_db @database/setup/04_archive_log.sql` | sets archive log mode for the trace work |
| 5 | `sqlplus / as sysdba @database/setup/05_verify.sql` | shows the PDB, user and tablespace state |
| 6 | `@database/ddl/01_create_tables.sql` | creates the six tables |
| 7 | `@database/ddl/02_constraints.sql` | primary keys, foreign keys, checks |
| 8 | `@database/ddl/03_indexes.sql` | indexes |
| 9 | `@database/ddl/04_views.sql` | three reporting views |
| 10 | `@database/dml/05_staging_load.sql` | loads the CSV into staging |
| 11 | `@database/dml/06_clean.sql` | cleans and converts the raw values |
| 12 | `@database/dml/07_load_tables.sql` | fills the six business tables |
| 13 | `@plsql/packages/01_pkg_solarpay_billing.sql` | billing package |
| 14 | `@plsql/functions/*.sql` | four functions |
| 15 | `@plsql/procedures/*.sql` | five procedures |
| 16 | `@plsql/triggers/01_…07_security_roles.sql` | audit objects, guards and roles |
| 17 | `@plsql/analytics/*.sql` | window-function analyses |
| 18 | `@database/tests/08_…10_validation.sql` | constraint, cascade and validation tests |
| 19 | `@tests/01_…05_security_tests.sql` | compile, function, package, trigger and security tests |
| 20 | `@innovation/sql/01_dashboard_views.sql` | three dashboard views |

Results of steps 18 and 19 are written to [`tests/test_results.md`](tests/test_results.md).

To use the innovation dashboard, install Oracle APEX and Oracle REST Data
Services as shown in [`innovation/README.md`](innovation/README.md), then open
http://localhost:8080/ords/f?p=100.

## 6. PL/SQL, triggers and security

| Object | Type | Purpose |
|---|---|---|
| `PKG_SOLARPAY_BILLING` | package | `TOP_UP_ACCOUNT`, `CHARGE_ENERGY_USAGE`, `PROCESS_HOURLY_BILLING` |
| `FN_CALC_ENERGY_COST` | function | price for a quantity of energy |
| `FN_IS_ACCOUNT_ACTIVE` | function | true when the account status is `ACTIVE` |
| `FN_GET_ACCOUNT_BALANCE` | function | current balance of one account |
| `FN_GET_SYSTEM_TOTAL_WH` | function | total Wh of one solar system |
| `FN_IS_WORKING_DAY` | function | true on Monday to Friday, outside holidays |
| `PRC_TOP_UP_ACCOUNT` | procedure | single top-up |
| `PRC_CHARGE_ENERGY_USAGE` | procedure | charge one consumption record |
| `PRC_REGISTER_INSTALLATION` | procedure | create an installation and its account |
| `PRC_PROCESS_HOURLY_BILLING` | procedure | bill a batch of records |
| `PRC_SEARCH_CUSTOMERS` | procedure | bind-variable search, 10 rows maximum |
| `PRC_LOG_AUDIT` with `PKG_AUDIT_CTX` | procedure and package | write an `AUDIT_LOG` row |
| `TRG_CUSTOMERS_GUARD`, `TRG_INSTALLATIONS_GUARD`, `TRG_PREPAID_ACCOUNTS_GUARD`, `TRG_ACCOUNT_TRANSACTIONS_GUARD` | triggers | deny writes on working days and holidays |
| `TRG_CONSUMPTION_COMPOUND` | compound trigger | checks each row and the whole statement |

Security model:

| Role | Rights |
|---|---|
| `SP_APP_ROLE` | SELECT, INSERT and UPDATE on the six tables, EXECUTE on the package and the search procedure |
| `SP_READONLY_ROLE` | SELECT on the six tables and `HOLIDAYS` |
| `SP_AUDITOR_ROLE` | SELECT on `AUDIT_LOG` only |

Rules that hold today: no `DELETE` for the application role, no `ANY`
privilege, no DDL right, and the profile `SP_APP_PROFILE` limits failed logins
and idle time. Evidence: `screenshots/phase6/02_weekday_denied.png`,
`03_holiday_denied.png`, `04_audit_log.png`, `05_injection_blocked.png`,
`06_privilege_denied.png` and `07_auditor_role.png`.

## 7. Innovation

![Operations overview](innovation/screenshots/01_operations_overview.png)

The innovation is the **Oracle APEX operations dashboard** named in Phase 0.
Tool: Oracle APEX 26.2 with Oracle REST Data Services 26.3.2 on Java 21.

The pages use Cards regions for the key numbers and Interactive Reports for the
long lists.

| Page | Question it answers |
|---|---|
| 1 Home | what are the four headline numbers right now? |
| 2 Operations Overview | how many customers, accounts, credit and consumption do we have? |
| 3 Customer and Installation | which customer owns which system and account? |
| 4 Prepaid Account | what is each balance and status? |
| 5 Consumption Monitoring | how much does each system use? |
| 6 Alerts | which accounts need action now? |

It reads the real tables and views through the parsing schema `DAVY_ADMIN`.
Business rules stay in PL/SQL, so the dashboard cannot skip a trigger. Full
documentation, install steps and the APEX export are in
[`innovation/README.md`](innovation/README.md).

## 8. Data pipeline

![SolarPay data pipeline](docs/pipeline/data_pipeline.png)

Eight stages, as the brief asks: data source, quality check and design,
database, cleaning and loading, business logic, rules/security/auditing,
innovation, and final results. All figures on the dashboard come from a
`SELECT` on the loaded tables.

## 9. Challenges

1. **Empty tablespaces.** `SYSTEM` had 0 MB free and the APEX install needs
   space. Two datafiles were added before the install.
2. **Data quality.** The CSV holds one system per column and no timestamps.
   The data was reshaped into rows, and the missing hour was replaced by
   `HOUR_INDEX`.
3. **Weekday rule versus demos.** The Phase VI triggers stop writes on working
   days, so billing tests must run on a weekend or a public holiday.
4. **ORDS install rights.** ORDS stopped at `ORA-01031` with a non-SYS user;
   the install was rerun as SYS.
5. **APEX sample data.** The page wizard starts on sample data. Each page had
   to be set to "Local Database" and to a SQL query on the SolarPay views.
6. **Small database.** `SYSAUX` and `UNDO` were close to full, so the sizes
   were checked before every install step.

## 10. Future work

- A recharge form in APEX that calls `PKG_SOLARPAY_BILLING.TOP_UP_ACCOUNT`, so
  staff never type a balance by hand.
- A `DBMS_SCHEDULER` job for `PROCESS_HOURLY_BILLING`, with e-mail alerts for
  balances under 500 RWF.
- Charts per district and per system type, to compare consumption between
  sites.
- A role-based menu: agents see accounts, auditors see the audit log.
- Real timestamps for consumption, so the dashboard can show daily trends.
- A small mobile page for field technicians.

## 11. Repository structure

```
davy_20251SEN076_SolarPay/
├── README.md
├── data/raw/            dataset_card.md, original_dataset.csv, sample file
├── docs/
│   ├── research/        research_log.md
│   ├── proposal/        solar_pay_proposal.docx
│   ├── business_process/ diagram and explanation (pdf)
│   ├── design/          normalization.md, erd.png, data_dictionary.md
│   ├── pipeline/        data_pipeline.png
│   ├── presentation/    final .pptx
│   └── phase6_report.pdf
├── database/setup/      01_create_pdb.sql … 05_verify.sql
├── database/ddl/        01_create_tables.sql … 04_views.sql
├── database/dml/        05_staging_load.sql … 07_load_tables.sql
├── database/tests/      08_constraint_tests.sql … 10_validation.sql
├── plsql/               functions/ procedures/ packages/ analytics/ triggers/
├── queries/             joins, group by, subqueries, views, plan, audit log
├── tests/               01_compile_check.sql … 05_security_tests.sql, results
├── trace/               TKPROF output and comparison
├── innovation/          README.md, sql/, source/, screenshots/
└── screenshots/         PDB evidence, plus phase4/, phase5/, phase6/
```

## 12. References

Oracle. (2021). *Oracle Database 21c SQL and PL/SQL reference*.
https://docs.oracle.com/en/database/oracle/oracle-database/21/

Oracle. (2026). *Oracle APEX 26.2 documentation*.
https://docs.oracle.com/en/database/oracle/apex/

Oracle. (2026). *Oracle REST Data Services 26.3 documentation*.
https://docs.oracle.com/en/database/oracle/oracle-rest-data-services/

University of Oxford. (2025). *Understanding long-term energy use in off-grid
solar home systems in sub-Saharan Africa* [Data set]. Oxford University
Research Archive. https://ora.ox.ac.uk/objects/uuid:3d8abe24-aebb-4b64-9771-01287089dcae

BBOXX Ltd, University of Oxford, & contributing researchers. (2025).
*Final anonymised hourly consumption* (CC BY-NC 4.0). arXiv.
https://arxiv.org/abs/2502.14630
