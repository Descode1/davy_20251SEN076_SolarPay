# SolarPay Logical Data Dictionary

**Project:** SolarPay, Pay-As-You-Go Solar Energy Management System  
**Student:** Sugira Armel Davy  
**Student ID:** 20251SEN076  
**Course:** INSY 8311 Database Development with PL/SQL

## 1. System Overview

SolarPay is a Pay-As-You-Go (PAYG) Solar Energy Management System. It manages customer registration, solar system installations, prepaid accounts, account transactions, and electricity consumption records.

The database consists of six related entities. This is a logical data dictionary, so Oracle data types and column sizes are intentionally excluded.

## 2. Entities and Attributes

### 2.1 CUSTOMERS

Stores customer information.

| Attribute | Key | Required | Unique | Description |
|---|---|---|---|---|
| customer_id | PK | Yes | Yes | Unique customer identifier |
| first_name | | Yes | No | Customer's first name |
| last_name | | Yes | No | Customer's last name |
| phone_number | | Yes | Yes | Customer's primary phone number |
| email | | No | Yes, if provided | Customer's email address |
| address | | Yes | No | Customer's physical address |
| registration_date | | Yes | No | Date the customer registered |

### 2.2 SOLAR_SYSTEMS

Stores information about solar systems registered in SolarPay.

| Attribute | Key | Required | Unique | Description |
|---|---|---|---|---|
| system_id | PK | Yes | Yes | Unique internal system identifier |
| system_code | | Yes | Yes | Unique system reference, such as System_1 |
| system_type | | No | No | Solar system category or model |
| capacity_wh | | No | No | System energy capacity in watt-hours |
| system_status | | Yes | No | Current operational status |

### 2.3 INSTALLATIONS

Records the installation of solar systems for customers.

| Attribute | Key | Required | Unique | Description |
|---|---|---|---|---|
| installation_id | PK | Yes | Yes | Unique installation identifier |
| customer_id | FK | Yes | No | Customer receiving the installation |
| system_id | FK | Yes | No | Solar system being installed |
| installation_date | | Yes | No | Date of installation |
| installation_address | | Yes | No | Physical installation location |
| installation_status | | Yes | No | Current installation status |

### 2.4 PREPAID_ACCOUNTS

Stores prepaid account information associated with installations.

| Attribute | Key | Required | Unique | Description |
|---|---|---|---|---|
| account_id | PK | Yes | Yes | Unique prepaid account identifier |
| installation_id | FK | Yes | Yes | Associated installation |
| account_number | | Yes | Yes | Customer-facing account number |
| current_balance | | Yes | No | Available prepaid balance |
| account_status | | Yes | No | Account status |
| activation_date | | Yes | No | Date the account was activated |

### 2.5 ACCOUNT_TRANSACTIONS

Records all changes to prepaid account balances, including top-ups and energy charges.

| Attribute | Key | Required | Unique | Description |
|---|---|---|---|---|
| transaction_id | PK | Yes | Yes | Unique transaction identifier |
| account_id | FK | Yes | No | Account affected by the transaction |
| transaction_type | | Yes | No | Top-up or energy charge |
| amount | | Yes | No | Transaction amount |
| transaction_date | | Yes | No | Date and time of transaction |
| payment_method | | No | No | Payment method used for a top-up |
| payment_reference | | No | Yes, if provided | External payment reference |
| description | | No | No | Additional transaction details |

### 2.6 CONSUMPTION_RECORDS

Stores hourly electricity consumption measurements for solar systems.

| Attribute | Key | Required | Unique | Description |
|---|---|---|---|---|
| consumption_id | PK | Yes | Yes | Unique consumption record identifier |
| system_id | FK | Yes | No | Solar system being monitored |
| hour_index | | Yes | No | Sequential hourly index from the source dataset |
| consumption_wh | | No | No | Electricity consumed during the hour, in Wh |

**Candidate unique constraint:** The combination of `system_id` and `hour_index` should be unique.

## 3. Relationships and Cardinality

| Relationship | Cardinality | Description |
|---|---|---|
| CUSTOMERS → INSTALLATIONS | 1:M | A customer may have multiple installations. Each installation belongs to one customer. |
| SOLAR_SYSTEMS → INSTALLATIONS | 1:M | A solar system may appear in multiple installation records over its lifecycle. Each installation references one system. |
| INSTALLATIONS → PREPAID_ACCOUNTS | 1:0..1 | An installation may have one prepaid account. Each account belongs to one installation. |
| PREPAID_ACCOUNTS → ACCOUNT_TRANSACTIONS | 1:M | An account may have multiple transactions. Each transaction belongs to one account. |
| SOLAR_SYSTEMS → CONSUMPTION_RECORDS | 1:M | A solar system may have multiple consumption records. Each record belongs to one system. |

## 4. Business Rules

1. Every customer must have a unique customer identifier.
2. Every solar system must have a unique system code.
3. Each installation must reference an existing customer and solar system.
4. An installation can have at most one prepaid account.
5. Every account transaction must belong to an existing prepaid account.
6. Top-ups increase the prepaid balance, while energy charges decrease it.
7. Every consumption record must reference an existing solar system.
8. A solar system must not have duplicate consumption records for the same hour index.
9. Missing consumption values must remain distinguishable from measured zero values.

## 5. Data Source and Limitations

The consumption data is based on the research dataset **Understanding long-term energy use in off-grid solar home systems in sub-Saharan Africa**.

- Research paper: https://arxiv.org/abs/2502.14630
- Oxford repository: https://ora.ox.ac.uk/objects/uuid:3d8abe24-aebb-4b64-9771-01287089dcae

The dataset contains hourly electricity consumption measurements for 1,000 anonymised solar home systems.

The `system_code` attribute maps the source identifiers, such as `System_1`, to SolarPay's solar systems. The `hour_index` and `consumption_wh` attributes represent the hourly consumption measurements.

The research dataset does not contain customer profiles, installation records, prepaid account balances, or financial transactions. These are proposed operational entities for SolarPay and any example records for them must be identified as synthetic.

The source uses sequential hourly indices rather than actual calendar timestamps. Missing measurements must not be treated as zero consumption.