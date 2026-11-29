# Dataset Card: Solar Home System Hourly Energy Consumption

## 1. Dataset identification

| Field | Description |
|---|---|
| Dataset title | Understanding long-term energy use in off-grid solar home systems in sub-Saharan Africa |
| Original filename | `final_anon_hourly.csv` |
| Local filename | `original_dataset.csv` |
| Format | CSV |
| Source | University of Oxford Research Archive |
| Research preprint | https://arxiv.org/abs/2502.14630 |
| Repository | https://ora.ox.ac.uk/objects/uuid:3d8abe24-aebb-4b64-9771-01287089dcae |
| Licence | Creative Commons Attribution-NonCommercial 4.0 International (CC BY-NC 4.0) |
| Copyright | BBOXX Ltd, University of Oxford and the contributing researchers |
| Local file size | 297,284,685 bytes (approximately 297.3 MB) |
| Date obtained | 22 November 2026, based on the local file timestamp |

## 2. Dataset description

This dataset contains hourly electricity consumption measurements from 1,000 off-grid solar home systems in sub-Saharan Africa.

Each column represents a solar home system, identified using names following the pattern `System_1` through `System_1000`. Each row represents an hourly time step. The first field contains an hour index, while the remaining fields contain consumption measurements in watt-hours (Wh).

The source README indicates that the measurements were interpolated to hourly values. The dataset does not provide explicit timestamps. It assumes continuous hourly intervals.

The source reports between 391 and 1,232 days of observations per household/system.

**What one record represents:** One hourly time step containing consumption measurements across the 1,000 solar home systems. In the eventual relational representation, each system's measurement at a particular hour will become an individual consumption observation.

## 3. Data structure

The original dataset uses a wide CSV structure:

- One hour-index field.
- 1,000 solar-system measurement columns.
- One consumption value per system for each hourly observation, where available.

The dataset is not yet in a relational database format. A future transformation will represent each system-hour measurement as an individual record linked to a solar system.

## 4. Data quality assessment

The original file was inspected without modifying its contents.

### 4.1 Structural assessment

The file contains 29,569 lines.

| Finding | Count |
|---|---:|
| Lines with the expected 1,001 fields | 29,566 |
| Blank lines | 1 |
| Lines with 1,003 fields | 1 |
| Lines with 1,999 fields | 1 |

The line with 1,003 fields contains a header-like sequence. It begins with three unexpected fields followed by 1,000 system identifiers, from `System_1` to `System_1000`.

The line with 1,999 fields is structurally irregular. Inspection identified a non-numeric field at position 1000 containing two decimal-looking values joined together:

`1.4928627055311430.5252352239966183`

The reason for the irregular row width has not yet been established.

### 4.2 Missing values

The audit examined the 1,000 consumption fields in the 29,566 standard-width rows.

| Finding | Count |
|---|---:|
| Expected consumption fields | 29,566,000 |
| Empty consumption values | 14,068,656 |
| Non-empty consumption values | 15,497,344 |
| Rows containing at least one empty consumption value | 20,184 |

Empty consumption values represent approximately 47.59% of the expected consumption fields in the standard-width rows. Their underlying meaning has not been established, so they are recorded as empty values rather than assigned a specific interpretation.

### 4.3 Duplicate records

No duplicate complete rows were found among the 29,566 standard-width rows.

The hour indices in these rows were unique. They ranged from 1 to 29,567, with no duplicate indices. The indices 0 and 2 occur in the two structurally irregular lines rather than in standard-width rows.

### 4.4 Numeric validity and value range

The non-empty consumption fields in standard-width rows were checked for numeric validity.

| Check | Result |
|---|---:|
| Invalid non-empty consumption values | 0 |
| Minimum consumption | 0.0 Wh |
| Maximum consumption | Approximately 49.2229 Wh |
| Negative consumption values | 0 |

The irregular 1,999-field line contains one confirmed malformed non-numeric field. This is reported separately from the standard-width numeric assessment.

### 4.5 Quality assessment summary

The main quality issues identified are:

1. A blank line.
2. A header-like line with an unexpected structure.
3. An irregular line with 1,999 fields and a malformed value.
4. A substantial number of empty consumption values.
5. No duplicate standard-width records or duplicate hour indices.
6. No invalid non-empty numeric values in standard-width consumption fields.

No cleaning, replacement, interpolation, deletion, or restructuring has been performed as part of this assessment. These activities will be addressed in the later data-cleaning phase.

## 5. Personal data and anonymisation

The source dataset uses anonymous system identifiers rather than customer names, telephone numbers, national identification numbers, or other direct personal identifiers.

No additional personal data has been introduced into the raw file. Supporting SolarPay records such as customers, installations, payments, and technicians will be synthetic if needed for the database project. They will be stored separately and explicitly identified as synthetic.

## 6. Limitations and intended use

The dataset provides energy-consumption observations only. It does not contain:

- Customer profiles or contact information.
- Solar installation details or ownership records.
- Prepaid account balances.
- Payment transactions.
- Credit transactions.
- Technician assignments.
- Maintenance records.
- Battery readings.
- Notification records.

Consequently, the dataset can provide real consumption observations for the SolarPay project, but it cannot independently supply the operational records listed above.

The original dataset will remain unchanged in `data/raw/`. Any sampling, restructuring, cleaning, or conversion for database loading will be performed on separate working copies in later project phases.

## 7. Licence and attribution

This dataset is distributed under the Creative Commons Attribution-NonCommercial 4.0 International licence (CC BY-NC 4.0), as stated in its source repository.

Users of the dataset should provide appropriate attribution, include the licence information, and comply with its non-commercial-use conditions.

**Source attribution:** Understanding long-term energy use in off-grid solar home systems in sub-Saharan Africa. University of Oxford Research Archive. https://ora.ox.ac.uk/objects/uuid:3d8abe24-aebb-4b64-9771-01287089dcae

**Preprint:** https://arxiv.org/abs/2502.14630

## 8. Working Sample Dataset

A separate sample containing 500 valid hourly records was prepared from the original dataset for manageable analysis and subsequent database development.

**Sample filename:** `solarpay_sample_500.csv`

**Location:** `data/processed/`

The sample contains:
- 500 hourly records.
- 1,000 solar system identifiers.
- 500,000 possible consumption observations.
- Original consumption measurements in Wh.
- Original empty values preserved.
- Original hour indices retained.

Structurally irregular source lines were excluded from this working sample. No consumption values were invented, replaced, or interpolated during sample extraction.

The original dataset remains unchanged in `data/raw/`. The sample is intended for normalization exercises, relational modelling, and subsequent database implementation. It does not replace the complete source dataset.