# VA EHR Incident and Patient-Safety Tracking

## Project purpose

This project develops a normalized PostgreSQL database prototype for tracking electronic health record (EHR) performance incidents, data-quality concerns, configuration changes, remediation actions, and related patient-safety events.

The design is based on publicly available Department of Veterans Affairs oversight reports, including GAO and VA Office of Inspector General findings. It is a prototype for database-design and data-management analysis; it is not a reproduction of the VA's proprietary EHR schema and does not use real veteran medical information.

## Working title

**A Normalized Database Prototype for VA EHR Incident, Data-Quality, and Patient-Safety Tracking**

## Repository structure

```text
sql/
├── 01_create_schema.sql
├── 02_create_tables.sql
├── 03_constraints_indexes.sql
├── 04_seed_reference_data.sql
├── 05_insert_sample_data.sql
└── 06_analysis_queries.sql

docs/
└── relational-schema.md
```

## Database design

The design uses 16 relations. Associative relations resolve the many-to-many relationships between incidents and incident types, facilities, configuration changes, and patient-safety events.

The core traceability relationship is:

```text
PerformanceIncident → IncidentSafetyLink → PatientSafetyEvent
```

This addresses the documented need to better connect EHR performance incidents with potential negative patient outcomes.

## How to run in PostgreSQL

Run the files in this order using pgAdmin 4 or `psql`:

```text
1. sql/01_create_schema.sql
2. sql/02_create_tables.sql
3. sql/03_constraints_indexes.sql
4. sql/04_seed_reference_data.sql
5. sql/05_insert_sample_data.sql
6. sql/06_analysis_queries.sql
```

The sample records are synthetic and are included only to demonstrate relationships and reporting queries.

## Primary sources

- U.S. Government Accountability Office, *Electronic Health Records: VA Needs to Address Data Management Challenges for New System*, GAO-22-103718, 2022.
- U.S. Department of Veterans Affairs, Office of Inspector General, *VA Needs to Strengthen Controls to Address Electronic Health Record System Major Performance Incidents*, Audit 22-03591-231, 2024.
- U.S. Government Accountability Office, *Electronic Health Records: VA Making Incremental Improvements in New System but Needs Updated Cost Estimate and Schedule*, GAO-25-106874, 2025.
- U.S. Department of Veterans Affairs, *Electronic Health Record Data Interoperability*, 2019.

## Scope limitation

The database tracks incident-management and oversight information. It intentionally excludes complete patient charts, diagnoses, medications, names, Social Security numbers, and other protected health information.
