# SolarPay: Data Normalization and Database Design

**Course:** INSY 8311 – Database Development with PL/SQL  
**Project:** SolarPay – Pay-As-You-Go Solar Energy Management System  
**Student:** Sugira Armel Davy  
**Student ID:** 20251SEN076  
**Phase:** II – Data Sourcing and Normalization

---

## 1. Dataset Overview

The dataset selected for this project is titled **Understanding long-term energy use in off-grid solar home systems in sub-Saharan Africa**.

Source: https://arxiv.org/abs/2502.14630  
Official repository: https://ora.ox.ac.uk/objects/uuid:3d8abe24-aebb-4b64-9771-01287089dcae

The original dataset contains hourly electricity consumption measurements for 1,000 solar home systems. Each column represents a solar home system, while each row represents an hourly time step.

For the normalization exercise, a 500-row sample was created from the original dataset. The original dataset remains preserved separately and unchanged.

Each consumption value represents electricity demand measured in watt-hours (Wh).

### Dataset structure

- 500 sampled hourly records.
- 1,000 solar system identifiers.
- One hour index column.
- Up to 500,000 possible consumption measurements.
- Missing consumption values may occur.

The source dataset does not contain customer information, payment transactions, installation records, technicians, or maintenance information. These entities will be included in the wider SolarPay system design as proposed application entities, not as information obtained from the source dataset.

---

## 2. Unnormalized Form (UNF)

The original dataset uses a wide structure. Each hourly record contains a separate column for every solar system.

This structure contains a repeating group of system consumption attributes because the same type of measurement is repeated across 1,000 system columns.

### UNF sample

The following table shows five actual hourly records, displaying the first three system columns for readability.

| Hour Index | System_1 | System_2 | System_3 |
|---:|---:|---:|---:|
| 1 | 0.4263640266438016 | 0.5246000340792968 | 0.1839139977916152 |
| 3 | 0.4413019206570556 | 0.529804862349553 | 0.1916738998198545 |
| 4 | 0.6916410369058943 | 0.5284712992752125 | 0.1876157687479688 |
| 5 | 4.358884181511097 | 0.5278124732218396 | 0.1875637062272379 |
| 6 | 0.2442745924108735 | 0.3239703146848937 | 0.1993280186137946 |

**Problem identified:** The table contains a repeating group of consumption measurements represented by separate columns. Adding, removing, or querying individual system measurements requires working with a large number of columns.

**Transformation:** Convert the wide structure into a long structure where each row represents one solar system's consumption during one hour.

---

## 3. First Normal Form (1NF)

To achieve First Normal Form, the repeating system columns are converted into individual records.

Each row now contains:
- An hour index.
- A solar system identifier.
- One consumption measurement.

The resulting table is called `CONSUMPTION_1NF`.

### 1NF sample

| Hour Index | System Code | Consumption (Wh) |
|---:|---|---:|
| 1 | System_1 | 0.4263640266438016 |
| 1 | System_2 | 0.5246000340792968 |
| 1 | System_3 | 0.1839139977916152 |
| 3 | System_1 | 0.4413019206570556 |
| 3 | System_2 | 0.529804862349553 |

**Primary key:** `(hour_index, system_code)`

Each combination of an hour index and system code identifies one consumption measurement.

**Transformation explanation:** The repeating group of system consumption columns is removed by converting each system measurement into a separate row. Each field now contains a single value.

---

## 4. Second Normal Form (2NF)

In the 1NF table, the composite primary key consists of:

`(hour_index, system_code)`

The consumption measurement depends on the complete composite key. However, the system code identifies the solar system independently of the hour index.

This creates a partial dependency:

`system_code → system identity`

To remove this partial dependency, the table is divided into two related tables.

### 4.1 SOLAR_SYSTEMS

This table stores the identity of each solar system.

| system_id (PK) | system_code |
|---:|---|
| 1 | System_1 |
| 2 | System_2 |
| 3 | System_3 |

### 4.2 CONSUMPTION_RECORDS

This table stores the hourly consumption measurements and references the corresponding solar system.

| hour_index (PK) | system_id (PK, FK) | consumption_wh |
|---:|---:|---:|
| 1 | 1 | 0.4263640266438016 |
| 1 | 2 | 0.5246000340792968 |
| 1 | 3 | 0.1839139977916152 |
| 3 | 1 | 0.4413019206570556 |
| 3 | 2 | 0.529804862349553 |

**Primary key:** `(hour_index, system_id)`  
**Foreign key:** `system_id` references `SOLAR_SYSTEMS(system_id)`.

**Transformation explanation:** The partial dependency of system identity on `system_code`, which represents only part of the original composite key, is removed by transferring system identity into a separate `SOLAR_SYSTEMS` table.

---

## 5. Third Normal Form (3NF)

Third Normal Form requires that:
1. The table is already in Second Normal Form.
2. No non-key attribute depends transitively on the primary key.

The two tables produced in 2NF already satisfy these conditions.

### 5.1 Final 3NF tables

**SOLAR_SYSTEMS**

| Column | Key | Description |
|---|---|---|
| system_id | PK | Unique identifier for a solar system |
| system_code | UNIQUE | Original identifier from the dataset |

**CONSUMPTION_RECORDS**

| Column | Key | Description |
|---|---|---|
| hour_index | PK | Hourly time-step index |
| system_id | PK, FK | Identifies the solar system |
| consumption_wh | | Electricity consumption in watt-hours |

### Functional dependencies

For `SOLAR_SYSTEMS`:

`system_id → system_code`

For `CONSUMPTION_RECORDS`:

`(hour_index, system_id) → consumption_wh`

There are no transitive dependencies in either table.

**Transformation explanation:** No further decomposition is necessary because every non-key attribute depends directly on the primary key of its respective table, and no transitive dependency remains.

### 5.2 Final 3NF relationship

```text
SOLAR_SYSTEMS
-------------
PK system_id
   system_code (UNIQUE)
        |
        | 1
        |
        | M
CONSUMPTION_RECORDS
-------------------
PK  hour_index
PK  system_id
FK  system_id
    consumption_wh
```

One solar system can have multiple consumption records. Each consumption record belongs to exactly one solar system.

---

## 6. Comparison of Normalization Stages

| Normalization stage | Structure | Main issue addressed |
|---|---|---|
| UNF | One hour column and 1,000 system columns | Repeating groups |
| 1NF | One row per system per hour | Non-atomic repeating structure |
| 2NF | Separate system and consumption tables | Partial dependency |
| 3NF | Two tables with direct dependencies | Transitive dependency |

The final 3NF design contains two related tables.

---

## 7. Raw-to-Target Field Mapping

The original CSV contains one hour index column and 1,000 system columns.

The following mapping accounts for every type of source field.

| Original CSV field | Target table | Target column | Explanation |
|---|---|---|---|
| First column (`hour_index`) | CONSUMPTION_RECORDS | hour_index | Preserved as the hourly time-step identifier |
| System_1 through System_1000 column headers | SOLAR_SYSTEMS | system_code | Each column identifier becomes a system record |
| Consumption values under System_1 through System_1000 | CONSUMPTION_RECORDS | consumption_wh | Each measurement becomes an individual row linked to its system |
| Empty consumption values | CONSUMPTION_RECORDS | consumption_wh | Represent missing measurements; no value should be invented |
| Malformed source rows | None directly | None | Retained in raw data and excluded from the normalized sample pending investigation |

### Required transformations

1. Convert the wide CSV structure into a long relational structure.
2. Convert system column headers into individual system records.
3. Replace textual system identifiers in consumption records with system IDs.
4. Convert consumption measurements into numeric values during the cleaning and loading phase.
5. Preserve missing values as missing rather than replacing them with zero.
6. Preserve the hour index as the source time-step identifier.

**Important:** The original dataset has no explicit timestamps. Therefore, the `hour_index` must not be presented as a calendar date or timestamp. A timestamp would require an additional, documented assumption or an external data source.

---

## 8. Data Dictionary

The following data dictionary describes the logical 3NF design. Oracle data types and column sizes are intentionally excluded at this stage.

### 8.1 SOLAR_SYSTEMS

| Attribute | Description | Required? | Unique? | Key |
|---|---|---|---|---|
| system_id | Internal identifier for a solar system | Yes | Yes | PK |
| system_code | Original solar system identifier, such as System_1 | Yes | Yes | |

### 8.2 CONSUMPTION_RECORDS

| Attribute | Description | Required? | Unique? | Key |
|---|---|---|---|---|
| hour_index | Hourly time-step index from the source dataset | Yes | No | PK |
| system_id | Identifies the solar system associated with the measurement | Yes | No | PK, FK |
| consumption_wh | Electricity consumption measurement in watt-hours | No | No | |

The combination of `hour_index` and `system_id` must be unique.

`consumption_wh` is optional because the source dataset contains missing measurements.

---

## 9. Relationship and Cardinality

| Parent entity | Child entity | Relationship | Cardinality |
|---|---|---|---|
| SOLAR_SYSTEMS | CONSUMPTION_RECORDS | A solar system has consumption records | One-to-many |

**Optionality:**
- A consumption record must reference one solar system.
- A solar system may have zero or many consumption records.

The foreign key ensures that a consumption record cannot reference a system that does not exist in `SOLAR_SYSTEMS`.

---

## 10. Scope and Limitations of the Normalized Dataset

The selected source dataset supports the design of the solar system and electricity consumption entities.

It does not provide enough information to derive all the entities required by the wider SolarPay application.

The following are examples of additional application entities that may be introduced in the full SolarPay design:

- CUSTOMERS
- INSTALLATIONS
- PREPAID_ACCOUNTS
- PAYMENTS
- CREDIT_TRANSACTIONS
- BATTERY_READINGS
- MAINTENANCE_RECORDS
- TECHNICIANS

These entities represent proposed SolarPay functionality. Their records must be sourced separately or generated as clearly labelled synthetic data. They must not be presented as information obtained from the selected consumption dataset.

---

## 11. Conclusion

The selected dataset was examined and transformed through UNF, 1NF, 2NF, and 3NF.

The original wide structure was converted into a relational design consisting of `SOLAR_SYSTEMS` and `CONSUMPTION_RECORDS`.

The resulting design removes repeating groups and partial dependencies, and contains no transitive dependencies. It also establishes a clear primary-key and foreign-key relationship between solar systems and their hourly consumption measurements.

This normalized structure provides a foundation for integrating real consumption measurements into the wider SolarPay database system.