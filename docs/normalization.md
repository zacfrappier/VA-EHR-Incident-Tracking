# Normalization Analysis

## Project context

This document explains how the VA EHR incident-tracking prototype was transformed from a flat incident-record concept into the normalized relational schema used by the project.

The database is designed to support tracking of:

- EHR performance incidents
- affected VA facilities
- incident types
- responsible parties
- trouble tickets
- configuration changes
- root-cause analyses
- remediation actions
- patient-safety events

The final design uses 16 related tables. The tables are implemented in [`sql/02_create_tables.sql`](../sql/02_create_tables.sql), while additional indexes and a partial uniqueness rule are implemented in [`sql/03_constraints_indexes.sql`](../sql/03_constraints_indexes.sql).

## 1. Initial unnormalized design

Before normalization, the information could have been represented as one large incident record:

```text
IncidentRecord(
    IncidentID,
    IncidentTitle,
    IncidentDescription,
    EHRSystemName,
    EHRSystemVendor,
    EHRSystemVersion,
    Facility1,
    Facility2,
    IncidentType1,
    IncidentType2,
    ResponsibleParty1,
    ResponsibleParty2,
    TicketNumber1,
    TicketNumber2,
    ConfigurationChange,
    RootCause,
    RemediationAction,
    PatientSafetyEvent
)
```

This design creates several problems:

1. It has repeating groups, such as `Facility1`, `Facility2`, and `IncidentType1`, `IncidentType2`.
2. It has no practical limit on the number of facilities, types, parties, or tickets that can be recorded.
3. EHR system, facility, and responsible-party details would be repeated across many incident records.
4. Updating a vendor, facility, or party would require changing many rows.
5. Adding a facility or incident type could require adding another column.
6. Deleting the only incident involving a facility could unintentionally remove the only stored copy of that facility's information.
7. Different kinds of records, such as incidents, tickets, changes, and safety events, are mixed together even though they have different attributes and life cycles.

The normalization process separates these subjects and represents relationships with foreign keys and associative tables.

## 2. First Normal Form: 1NF

A relation is in First Normal Form when:

- each row represents one occurrence of the relation;
- each column contains one value for that row;
- repeating groups are removed; and
- each row can be uniquely identified by a key.

### Changes made for 1NF

### Repeating incident types

Instead of storing several type values in one incident row:

```text
IncidentID | IncidentType1 | IncidentType2
-----------|---------------|--------------
101        | Performance   | Data Quality
```

the design creates one type table and one relationship table:

```text
incident_type(
    incident_type_id PK,
    type_name,
    type_description
)

incident_type_assignment(
    incident_id PK/FK,
    incident_type_id PK/FK
)
```

Each row in `incident_type_assignment` represents one incident-type association.

### Repeating affected facilities

Instead of storing `Facility1`, `Facility2`, and additional facility columns, the design uses:

```text
facility(
    facility_id PK,
    facility_name,
    facility_type,
    location,
    visn
)

incident_facility(
    incident_id PK/FK,
    facility_id PK/FK,
    facility_impact_description
)
```

An incident affecting three facilities produces three rows in `incident_facility`, not three columns in `performance_incident`.

### Repeating responsible parties

Responsible parties and their general information are stored once:

```text
responsible_party(
    party_id PK,
    party_name,
    party_type,
    contact_information
)
```

The assignment of a party to a particular incident is stored separately:

```text
incident_responsibility(
    incident_id PK/FK,
    party_id PK/FK,
    responsibility_role,
    start_time PK,
    end_time,
    is_current
)
```

This allows an incident to have multiple responsible parties and allows responsibility to change over time.

### Separating different record types

The flat record also mixed several different subjects together. These were separated into their own relations:

```text
trouble_ticket
configuration_change
root_cause_analysis
remediation_action
patient_safety_event
```

Each table contains attributes appropriate to its own subject and has its own primary key.

### 1NF result

After applying 1NF, the design no longer uses repeating columns or lists of related records. Each occurrence is represented by a separate row, and each table has a key that identifies that row.

## 3. Second Normal Form: 2NF

A relation is in Second Normal Form when:

1. it is already in 1NF; and
2. every non-key attribute depends on the entire primary key, not only part of a composite key.

2NF is most important for the associative tables because they use composite primary keys.

### `incident_type_assignment`

```text
incident_type_assignment(
    incident_id PK/FK,
    incident_type_id PK/FK
)
```

This table has no non-key attributes. Its row exists only to represent the complete incident-type relationship, so there can be no partial dependency.

### `incident_facility`

```text
incident_facility(
    incident_id PK/FK,
    facility_id PK/FK,
    facility_impact_description
)
```

`facility_impact_description` depends on the combination of `incident_id` and `facility_id`. It describes how that particular facility was affected by that particular incident.

It does not depend only on:

- `incident_id`, because one incident may affect multiple facilities differently; or
- `facility_id`, because one facility may be affected by many incidents differently.

### `incident_change_link`

```text
incident_change_link(
    incident_id PK/FK,
    change_request_id PK/FK,
    relationship_type,
    evidence_description
)
```

The relationship and evidence fields describe the specific connection between an incident and a configuration change. They depend on the complete pair of key values.

### `incident_safety_link`

```text
incident_safety_link(
    incident_id PK/FK,
    safety_event_id PK/FK,
    relationship_type,
    evidence_description,
    confidence_level,
    reviewed_by_party_id FK,
    reviewed_at
)
```

These attributes describe the relationship between one incident and one patient-safety event. They are not attributes of the incident alone or the safety event alone.

### `incident_responsibility`

The responsibility table uses the relationship identity:

```text
incident_id + party_id + start_time
```

The role, end time, and current-status fields describe that particular responsibility assignment. This design also permits historical responsibility assignments for the same incident and party.

### 2NF result

After applying 2NF:

- relationship-specific attributes are stored in relationship tables;
- attributes do not depend on only part of a composite key; and
- entity-specific information remains in its own entity table.

Tables with a single-column primary key automatically avoid partial-key dependencies because there is no portion of the key for an attribute to depend on separately.

## 4. Third Normal Form: 3NF

A relation is in Third Normal Form when:

1. it is already in 2NF; and
2. non-key attributes depend only on the primary key and not on another non-key attribute.

The main 3NF change was removing information about one entity from tables describing another entity.

### EHR system information

An unnormalized incident table might repeat the following for every incident:

```text
IncidentID | EHRSystemName | Vendor       | Version
-----------|---------------|--------------|--------
101        | Oracle Health | Oracle       | 1.2
102        | Oracle Health | Oracle       | 1.2
```

The normalized design stores system information once:

```text
ehr_system(
    ehr_system_id PK,
    system_name,
    system_type,
    vendor,
    version,
    system_status
)
```

`performance_incident` stores only `ehr_system_id` as a foreign key. The vendor and version depend on the EHR system, not directly on the incident.

### Facility information

Facility name, type, location, and VISN are stored in `facility`. The incident table does not repeat those attributes. The `incident_facility` table records which facilities were affected.

### Responsible-party information

Party name, party type, and contact information are stored in `responsible_party`. Incident assignments, requested-by values, analysts, and assignees refer to the party through foreign keys.

### Incident-type information

The type name and description are stored in `incident_type`. An incident connects to a type through `incident_type_assignment` rather than duplicating the type description in every incident.

### System-component information

Component information is separated from the EHR system:

```text
system_component(
    component_id PK,
    ehr_system_id FK,
    component_name,
    component_type,
    description
)
```

The component attributes depend on `component_id`, while system vendor, version, and status remain in `ehr_system`.

### Operational and safety records

The following tables were separated because their attributes describe independent subjects:

| Table | Information stored |
|---|---|
| `performance_incident` | The incident itself and its timeline/status |
| `trouble_ticket` | Work-management ticket information |
| `configuration_change` | Requested or implemented system changes |
| `root_cause_analysis` | Analysis of why an incident occurred |
| `remediation_action` | Corrective or preventive work |
| `patient_safety_event` | The patient-safety event and its outcome |

This prevents attributes such as `ticket_status`, `root_cause_summary`, and `action_status` from being placed in the incident table where they would create unnecessary null values and update anomalies.

### 3NF result

After applying 3NF, each non-key attribute is stored with the entity or relationship it describes. Entity details are not repeatedly copied into incident, ticket, or action records.

## 5. Final normalized schema

The final tables are:

1. `facility`
2. `ehr_system`
3. `system_component`
4. `performance_incident`
5. `incident_type`
6. `incident_type_assignment`
7. `incident_facility`
8. `responsible_party`
9. `incident_responsibility`
10. `trouble_ticket`
11. `configuration_change`
12. `incident_change_link`
13. `root_cause_analysis`
14. `remediation_action`
15. `patient_safety_event`
16. `incident_safety_link`

The central incident relation is kept focused:

```text
performance_incident(
    incident_id PK,
    ehr_system_id FK,
    incident_title,
    incident_description,
    reported_at,
    start_time,
    end_time,
    resolved_at,
    priority,
    incident_status,
    patient_care_impact
)
```

Other information is connected through foreign keys and associative relations.

## 6. Normalization benefits for this project

The normalized design helps the prototype address the data-management problems described in the project literature:

- **Reduced duplication:** EHR systems, facilities, parties, and incident types are stored once.
- **Improved consistency:** A system vendor or facility name can be updated in one location.
- **Better traceability:** Incidents can be connected to tickets, changes, analyses, remediation, and safety events.
- **Flexible relationships:** One incident can affect many facilities, have many types, and involve many parties.
- **Historical tracking:** Responsibility assignments and operational actions can change without overwriting the original relationship history.
- **Improved reporting:** Foreign keys and indexes support queries across incidents, facilities, systems, changes, and safety events.
- **Reduced null-heavy records:** Ticket, root-cause, remediation, and safety-event attributes are stored only when those records exist.

## 7. Normalization assumptions and limitations

This prototype treats descriptive fields such as `contact_information`, `contributing_factors`, and `evidence_description` as single text values. That is reasonable for a demonstration database when the values are read as descriptions rather than individually queried items.

If future requirements require separate contact methods or individually searchable contributing factors, those values could be decomposed further. For example:

```text
responsible_party_contact(
    party_contact_id PK,
    party_id FK,
    contact_type,
    contact_value
)
```

The current design is therefore intended as a normalized capstone prototype for incident, data-quality, and patient-safety tracking. It is not intended to reproduce the VA's proprietary production EHR schema.

## Summary

The database was normalized by:

1. removing repeating groups and making values atomic for 1NF;
2. separating relationship-specific attributes so they depend on complete keys for 2NF; and
3. separating entity information to eliminate transitive dependencies for 3NF.

The final SQL schema is the result of normalization. This document provides the explanation and evidence of the design process; it does not need to be executed as SQL.
