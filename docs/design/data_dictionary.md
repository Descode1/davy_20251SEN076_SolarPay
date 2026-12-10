# SolarPay Physical Data Dictionary

**Project:** SolarPay, Pay-As-You-Go Solar Energy Management System  
**Student:** Sugira Armel Davy  
**Student ID:** 20251SEN076  
**Group:** B  
**Course:** INSY 8311 Database Development with PL/SQL  
**Database:** Oracle Database 21c

## 1. System Overview

SolarPay is a Pay-As-You-Go (PAYG) Solar Energy Management System. It manages customer registration, solar system installations, prepaid accounts, account transactions, and hourly electricity consumption records.

The database consists of six related entities:

1. CUSTOMERS
2. SOLAR_SYSTEMS
3. INSTALLATIONS
4. PREPAID_ACCOUNTS
5. ACCOUNT_TRANSACTIONS
6. CONSUMPTION_RECORDS

This physical data dictionary defines the Oracle data types, column sizes, nullability, keys, constraints, and purpose of each column.

## 2. Naming Conventions

| Database object | Naming convention | Example |
|---|---|---|
| Primary key | `pk_<table>` | `pk_customers` |
| Foreign key | `fk_<child>_<parent>` | `fk_installations_customers` |
| Unique constraint | `uq_<table>_<column>` | `uq_customers_phone_number` |
| Check constraint | `ck_<table>_<column>` | `ck_account_transactions_amount` |
| Index | `idx_<table>_<column>` | `idx_installations_customer_id` |
| View | `vw_<purpose>` | `vw_customer_installations` |

All constraints should be explicitly named, enabled, and validated.

## 3. Physical Table Definitions

### 3.1 CUSTOMERS

**Purpose:** Stores personal and contact information for customers registered in SolarPay.

| Column | Oracle data type | NULL? | Key / Constraint | Description |
|---|---|---|---|---|
| customer_id | NUMBER(10) | NOT NULL | PK: `pk_customers` | Unique internal identifier for each customer. |
| first_name | VARCHAR2(50) | NOT NULL | | Customer's first name. |
| last_name | VARCHAR2(50) | NOT NULL | | Customer's last name. |
| phone_number | VARCHAR2(20) | NOT NULL | UQ: `uq_customers_phone_number` | Customer's primary phone number. |
| email | VARCHAR2(100) | NULL | UQ: `uq_customers_email` | Customer's email address, if provided. |
| address | VARCHAR2(200) | NOT NULL | | Customer's physical address. |
| registration_date | DATE | NOT NULL | | Date the customer registered with SolarPay. |

**Design notes:**
- `customer_id` is the primary key.
- Phone numbers are stored as text to preserve leading zeros and international prefixes.
- Email is optional but must be unique when supplied.
- Oracle unique constraints permit multiple NULL values, which supports optional email addresses.

### 3.2 SOLAR_SYSTEMS

**Purpose:** Stores information about solar systems registered in the SolarPay database.

| Column | Oracle data type | NULL? | Key / Constraint | Description |
|---|---|---|---|---|
| system_id | NUMBER(10) | NOT NULL | PK: `pk_solar_systems` | Unique internal identifier for each solar system. |
| system_code | VARCHAR2(30) | NOT NULL | UQ: `uq_solar_systems_system_code` | Unique system reference, such as `System_1`. |
| system_type | VARCHAR2(50) | NULL | | Solar system category or model. |
| capacity_wh | NUMBER(10) | NULL | CK: `ck_solar_systems_capacity_wh` | Rated energy capacity in watt-hours, when known. |
| system_status | VARCHAR2(20) | NOT NULL | CK: `ck_solar_systems_system_status` | Current operational status of the solar system. |

**Design notes:**
- `system_code` maps the anonymised identifiers in the research dataset to SolarPay system records.
- `capacity_wh` is optional because the source dataset does not provide all system specifications.
- Proposed capacity validation: capacity must be greater than zero when provided.
- Proposed status values: `ACTIVE`, `INACTIVE`, `MAINTENANCE`.

### 3.3 INSTALLATIONS

**Purpose:** Records the installation of solar systems for customers.

| Column | Oracle data type | NULL? | Key / Constraint | Description |
|---|---|---|---|---|
| installation_id | NUMBER(10) | NOT NULL | PK: `pk_installations` | Unique identifier for each installation. |
| customer_id | NUMBER(10) | NOT NULL | FK: `fk_installations_customers` | References the customer receiving the installation. |
| system_id | NUMBER(10) | NOT NULL | FK: `fk_installations_solar_systems` | References the solar system being installed. |
| installation_date | DATE | NOT NULL | | Date the solar system was installed. |
| installation_address | VARCHAR2(200) | NOT NULL | | Physical location where the system was installed. |
| installation_status | VARCHAR2(20) | NOT NULL | CK: `ck_installations_installation_status` | Current status of the installation. |

**Design notes:**
- Each installation must reference an existing customer and solar system.
- A customer can have multiple installation records.
- A solar system can appear in multiple installation records over its lifecycle.
- Proposed status values: `PENDING`, `COMPLETED`, `CANCELLED`.
- Both foreign keys use `ON DELETE NO ACTION` to prevent deleting customers or solar systems that are referenced by installation records.

### 3.4 PREPAID_ACCOUNTS

**Purpose:** Stores prepaid account information associated with solar installations.

| Column | Oracle data type | NULL? | Key / Constraint | Description |
|---|---|---|---|---|
| account_id | NUMBER(10) | NOT NULL | PK: `pk_prepaid_accounts` | Unique identifier for each prepaid account. |
| installation_id | NUMBER(10) | NOT NULL | FK: `fk_prepaid_accounts_installations`; UQ: `uq_prepaid_accounts_installation_id` | References the installation associated with the account. |
| account_number | VARCHAR2(30) | NOT NULL | UQ: `uq_prepaid_accounts_account_number` | Customer-facing prepaid account number. |
| current_balance | NUMBER(12,2) | NOT NULL | CK: `ck_prepaid_accounts_current_balance` | Current available prepaid balance. |
| account_status | VARCHAR2(20) | NOT NULL | CK: `ck_prepaid_accounts_account_status` | Current status of the prepaid account. |
| activation_date | DATE | NOT NULL | | Date the prepaid account was activated. |

**Design notes:**
- `installation_id` is both a foreign key and a unique column. This enforces the rule that an installation can have at most one prepaid account.
- `current_balance` uses two decimal places to support monetary values.
- Proposed balance validation: the balance cannot be negative.
- Proposed status values: `ACTIVE`, `SUSPENDED`, `CLOSED`.
- The foreign key uses `ON DELETE NO ACTION` to preserve account records associated with installations.

### 3.5 ACCOUNT_TRANSACTIONS

**Purpose:** Records all changes to prepaid account balances, including top-ups and energy charges.

| Column | Oracle data type | NULL? | Key / Constraint | Description |
|---|---|---|---|---|
| transaction_id | NUMBER(10) | NOT NULL | PK: `pk_account_transactions` | Unique identifier for each account transaction. |
| account_id | NUMBER(10) | NOT NULL | FK: `fk_account_transactions_prepaid_accounts` | References the prepaid account affected by the transaction. |
| transaction_type | VARCHAR2(20) | NOT NULL | CK: `ck_account_transactions_transaction_type` | Indicates whether the transaction is a top-up or energy charge. |
| amount | NUMBER(12,2) | NOT NULL | CK: `ck_account_transactions_amount` | Monetary amount of the transaction. |
| transaction_date | DATE | NOT NULL | | Date and time the transaction occurred. |
| payment_method | VARCHAR2(30) | NULL | | Payment method used for a top-up, if applicable. |
| payment_reference | VARCHAR2(50) | NULL | UQ: `uq_account_transactions_payment_reference` | External payment reference, if available. |
| description | VARCHAR2(255) | NULL | | Additional details about the transaction. |

**Design notes:**
- Each transaction must belong to an existing prepaid account.
- Proposed transaction types: `TOP_UP` and `ENERGY_CHARGE`.
- The transaction amount must be greater than zero. The transaction type determines whether the amount increases or decreases the account balance.
- Payment details are optional because energy charges may not have an external payment reference.
- The foreign key uses `ON DELETE CASCADE`. Deleting a prepaid account therefore deletes its associated transaction records.
- Oracle DATE stores both date and time components.

### 3.6 CONSUMPTION_RECORDS

**Purpose:** Stores hourly electricity consumption measurements for registered solar systems.

| Column | Oracle data type | NULL? | Key / Constraint | Description |
|---|---|---|---|---|
| consumption_id | NUMBER(10) | NOT NULL | PK: `pk_consumption_records` | Unique identifier for each consumption record. |
| system_id | NUMBER(10) | NOT NULL | FK: `fk_consumption_records_solar_systems`; part of UQ: `uq_consumption_records_system_hour` | References the solar system being monitored. |
| hour_index | NUMBER(10) | NOT NULL | Part of UQ: `uq_consumption_records_system_hour` | Sequential hourly index from the source dataset. |
| consumption_wh | NUMBER(12,2) | NULL | CK: `ck_consumption_records_consumption_wh` | Electricity consumed during the hour, measured in watt-hours. |

**Design notes:**
- Each consumption record must reference an existing solar system.
- The combination of `system_id` and `hour_index` must be unique. This prevents duplicate readings for the same system and hour.
- `consumption_wh` is nullable because missing measurements must remain distinguishable from a measured value of zero.
- When a consumption value is present, it must not be negative.
- The foreign key uses `ON DELETE NO ACTION` to preserve solar system records referenced by consumption history.

## 4. Relationships and Referential Integrity

| Parent table | Child table | Relationship | Foreign key | Delete rule |
|---|---|---|---|---|
| CUSTOMERS | INSTALLATIONS | 1:M | `fk_installations_customers` | NO ACTION |
| SOLAR_SYSTEMS | INSTALLATIONS | 1:M | `fk_installations_solar_systems` | NO ACTION |
| INSTALLATIONS | PREPAID_ACCOUNTS | 1:0..1 | `fk_prepaid_accounts_installations` | NO ACTION |
| PREPAID_ACCOUNTS | ACCOUNT_TRANSACTIONS | 1:M | `fk_account_transactions_prepaid_accounts` | CASCADE |
| SOLAR_SYSTEMS | CONSUMPTION_RECORDS | 1:M | `fk_consumption_records_solar_systems` | NO ACTION |

### Referential action explanation

- **NO ACTION:** Prevents deletion of a parent record while dependent child records exist.
- **CASCADE:** Deleting a prepaid account automatically deletes its associated account transactions.
- **SET NULL:** Not used in this design because all five foreign key columns are mandatory and defined as NOT NULL. Making any of these relationships optional solely to use SET NULL would weaken the business rules.

Oracle does not support `ON UPDATE CASCADE`. Primary and referenced key values should therefore be treated as stable identifiers.

## 5. Constraint Summary

### 5.1 Primary key constraints

| Constraint name | Table | Column |
|---|---|---|
| `pk_customers` | CUSTOMERS | customer_id |
| `pk_solar_systems` | SOLAR_SYSTEMS | system_id |
| `pk_installations` | INSTALLATIONS | installation_id |
| `pk_prepaid_accounts` | PREPAID_ACCOUNTS | account_id |
| `pk_account_transactions` | ACCOUNT_TRANSACTIONS | transaction_id |
| `pk_consumption_records` | CONSUMPTION_RECORDS | consumption_id |

### 5.2 Unique constraints

| Constraint name | Table | Column(s) | Purpose |
|---|---|---|---|
| `uq_customers_phone_number` | CUSTOMERS | phone_number | Prevents duplicate customer phone numbers. |
| `uq_customers_email` | CUSTOMERS | email | Prevents duplicate supplied email addresses. |
| `uq_solar_systems_system_code` | SOLAR_SYSTEMS | system_code | Ensures each source system code is unique. |
| `uq_prepaid_accounts_installation_id` | PREPAID_ACCOUNTS | installation_id | Allows at most one account per installation. |
| `uq_prepaid_accounts_account_number` | PREPAID_ACCOUNTS | account_number | Ensures account numbers are unique. |
| `uq_account_transactions_payment_reference` | ACCOUNT_TRANSACTIONS | payment_reference | Prevents duplicate supplied payment references. |
| `uq_consumption_records_system_hour` | CONSUMPTION_RECORDS | system_id, hour_index | Prevents duplicate hourly readings for a system. |

### 5.3 Check constraints

| Constraint name | Table | Validation rule |
|---|---|---|
| `ck_solar_systems_capacity_wh` | SOLAR_SYSTEMS | `capacity_wh > 0` when supplied. |
| `ck_solar_systems_system_status` | SOLAR_SYSTEMS | Status must be `ACTIVE`, `INACTIVE`, or `MAINTENANCE`. |
| `ck_installations_installation_status` | INSTALLATIONS | Status must be `PENDING`, `COMPLETED`, or `CANCELLED`. |
| `ck_prepaid_accounts_current_balance` | PREPAID_ACCOUNTS | `current_balance >= 0`. |
| `ck_prepaid_accounts_account_status` | PREPAID_ACCOUNTS | Status must be `ACTIVE`, `SUSPENDED`, or `CLOSED`. |
| `ck_account_transactions_transaction_type` | ACCOUNT_TRANSACTIONS | Type must be `TOP_UP` or `ENERGY_CHARGE`. |
| `ck_account_transactions_amount` | ACCOUNT_TRANSACTIONS | `amount > 0`. |
| `ck_consumption_records_consumption_wh` | CONSUMPTION_RECORDS | `consumption_wh >= 0` when supplied. |

**Note:** The check-constraint values above are proposed implementation rules. They must be used consistently in the ERD, SQL scripts, and test cases.

## 6. Normalization and Design Justification

The database is designed to satisfy Third Normal Form (3NF).

### First Normal Form (1NF)
- Each table has a primary key.
- Each column stores a single atomic value.
- Repeating groups and multivalued attributes are avoided.

### Second Normal Form (2NF)
- The tables use single-column primary keys.
- Non-key attributes depend on their respective table's primary key.
- The composite unique constraint on consumption records does not introduce partial dependencies because `consumption_id` remains the primary key.

### Third Normal Form (3NF)
- Non-key attributes depend on the primary key, the whole key, and nothing but the key.
- Customer details are stored in CUSTOMERS rather than repeated in INSTALLATIONS.
- Solar system details are stored in SOLAR_SYSTEMS.
- Prepaid account details are separated from account transactions.
- Hourly consumption measurements are stored separately from solar system information.

This separation reduces data duplication and helps maintain data integrity.

## 7. Data Source and Limitations

The consumption data is based on the research dataset **Understanding long-term energy use in off-grid solar home systems in sub-Saharan Africa**.

- Research paper: https://arxiv.org/abs/2502.14630
- Oxford repository: https://ora.ox.ac.uk/objects/uuid:3d8abe24-aebb-4b64-9771-01287089dcae

The dataset contains hourly electricity consumption measurements for 1,000 anonymised solar home systems.

The source identifiers, such as `System_1`, map to SolarPay's `system_code` attribute. The `hour_index` and `consumption_wh` columns represent sequential hourly consumption measurements.

The research dataset does not contain customer profiles, installation records, prepaid account balances, or financial transactions. These are proposed operational entities for SolarPay. Any example records created for these entities must be identified as synthetic.

The source uses sequential hourly indices rather than actual calendar timestamps. Missing measurements must not be treated as zero consumption.

## 8. Implementation Notes

1. Create parent tables before child tables.
2. Create primary key, unique, check, and foreign key constraints with the names specified in this document.
3. Ensure all constraints are enabled and validated.
4. Create indexes for foreign keys and frequently queried columns in the designated index tablespace.
5. Use synthetic labels when generating sample operational data that is not present in the research dataset.
6. Keep this dictionary consistent with the ERD and all SQL scripts.
