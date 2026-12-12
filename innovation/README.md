# Oracle APEX Operations Dashboard (Phase VII innovation)

SolarPay staff need one screen that shows prepaid credit, customers and
consumption. This folder holds that tool. It runs on the same pluggable
database as the rest of the project, so every number on the screen comes from
a live `SELECT`, not from a mock-up.

| Item | Value |
|---|---|
| Tool | Oracle APEX 26.2.0 |
| Web listener | Oracle REST Data Services 26.3.2 |
| Database | Oracle Database 21c, PDB `B_20251SEN076_DAVY_SP_DB` |
| Java | 21.0.6 |
| APEX workspace | `SOLARPAY` |
| Workspace user | `ADMIN` |
| Parsing schema | `DAVY_ADMIN` |
| Application | `SolarPay Operations Dashboard`, app ID 100 |
| URL | http://localhost:8080/ords/f?p=100 |

## 1. Pages

| Page | Name | Type | Source |
|---|---|---|---|
| 1 | Home | Cards, 4 headline KPIs | `CUSTOMERS`, `PREPAID_ACCOUNTS`, `VW_ACCOUNT_ALERTS` |
| 2 | Operations Overview | Cards, 10 KPIs | `VW_OPS_OVERVIEW` |
| 3 | Customer and Installation | Interactive Report | `VW_CUSTOMER_INSTALLATIONS` |
| 4 | Prepaid Account | Interactive Report | `PREPAID_ACCOUNTS` |
| 5 | Consumption Monitoring | Interactive Report | `VW_SYSTEM_CONSUMPTION_SUMMARY` |
| 6 | Alerts | Interactive Report | `VW_ACCOUNT_ALERTS` |
| 9999 | Login | APEX authentication | - |

Page 1 is the landing page. It shows four cards: customers, active prepaid
accounts, total prepaid balance and accounts that need action.

Pages 1 and 2 are Cards regions, so the numbers read as tiles. Pages 3 to 6
are Interactive Reports: users can search, filter, sort, group and export to
CSV without any extra code. The views behind pages 2, 5 and 6 are created by
`sql/01_dashboard_views.sql`.

## 2. Why the rules stay safe

The dashboard is read-only for the reporting pages. It reads the tables that
the Phase VI triggers protect, so no page can write a row on a weekday or a
public holiday. When recharge is added later it must call
`PKG_SOLARPAY_BILLING.TOP_UP_ACCOUNT`; the procedure `PRC_TOP_UP_ACCOUNT` has no
grant for `SP_APP_ROLE` and is not used.

How the tool connects safely:

- The browser talks to ORDS on `localhost:8080` only; the database port is not
  opened to the browser.
- ORDS uses its own runtime user (`ORDS_PUBLIC_USER`) and the PL/SQL gateway user
  `APEX_PUBLIC_USER`. Neither of them owns the SolarPay tables.
- APEX parses SQL as `DAVY_ADMIN`, the owner of the tables, so no extra `ANY`
  privilege is needed.
- Page 2 to page 6 hold no INSERT, UPDATE or DELETE at all. If a write page is
  added, it must call the package, and the guard triggers still apply.
- No password or connection string is stored in this folder; replace
  `<your_password>` in your own copy.

## 3. Install steps that were run

The steps below were executed once on this machine. Keep them for the demo
report.

1. Tablespaces were full, so two datafiles were added:

   ```sql
   ALTER TABLESPACE SYSTEM ADD DATAFILE '...\SYSTEM02.DBF' SIZE 1024M AUTOEXTEND ON;
   ALTER TABLESPACE SYSAUX ADD DATAFILE '...\SYSAUX02.DBF' SIZE 2048M AUTOEXTEND ON;
   ```

2. APEX was installed in the PDB, as SYS, from the apex folder:

   ```bash
   sqlplus "/@//localhost:1521/b_20251sen076_davy_sp_db as sysdba" \
     @apexins.sql SYSAUX SYSAUX TEMP /i/
   ```

3. The APEX instance administrator was created with `apxchpwd.sql`.

4. The workspace and its administrator were created in PL/SQL:

   ```sql
   BEGIN
     APEX_INSTANCE_ADMIN.ADD_WORKSPACE(
       p_workspace      => 'SOLARPAY',
       p_primary_schema => 'DAVY_ADMIN');
   END;
   /
   ```

5. ORDS was installed and started:

   ```bash
   java -jar ords.war --config C:/ords_config install \
     --db-hostname localhost --db-port 1521 \
     --db-servicename b_20251sen076_davy_sp_db \
     --admin-user sys --gateway-user APEX_PUBLIC_USER \
     --gateway-mode proxied --feature-sdw true

   java -jar ords.war --config C:/ords_config serve
   ```

6. The five pages were added with App Builder, and the app was exported to
   `source/f100_solarpay_operations_dashboard.sql`.

To start the tool again after a reboot, run the last command (ORDS) and open
http://localhost:8080/ords/f?p=100.

## 4. Files

| File | Meaning |
|---|---|
| `sql/01_dashboard_views.sql` | the three dashboard views |
| `source/f100_solarpay_operations_dashboard.sql` | full APEX export of app 100 (import with SQLcl or SQL*Plus as the parsing schema) |
| `screenshots/00_home_overview.png` | page 1, live data |
| `screenshots/01_operations_overview.png` | page 2, live data |
| `screenshots/02_customer_installation.png` | page 3, live data |
| `screenshots/03_prepaid_account.png` | page 4, live data |
| `screenshots/04_consumption_monitoring.png` | page 5, live data |
| `screenshots/05_alerts.png` | page 6, live data |

## 5. Screenshots

### Page 1 — Home

![Home dashboard with live data](screenshots/00_home_overview.png)

### Page 2 — Operations Overview

![Operations overview with live data](screenshots/01_operations_overview.png)

### Page 3 — Customer and Installation

![Customer and installation report with live data](screenshots/02_customer_installation.png)

### Page 4 — Prepaid Account

![Prepaid account report with live data](screenshots/03_prepaid_account.png)

### Page 5 — Consumption Monitoring

![Consumption monitoring report with live data](screenshots/04_consumption_monitoring.png)

### Page 6 — Alerts

![Alerts report with live data](screenshots/05_alerts.png)

## 6. Known limits

- The recharge form is not built yet. Top-ups are still done through
  `PKG_SOLARPAY_BILLING.TOP_UP_ACCOUNT`.
- Consumption records have no timestamps, so page 5 reports totals per system,
  not per hour.
