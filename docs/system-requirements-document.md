# System Requirements Document

## Project

**A Normalized Database Prototype for VA EHR Incident, Data-Quality, and Patient-Safety Tracking**

## 1. Enterprise domain

The project models operational oversight for a complex electronic health record (EHR) environment. The intended users are EHR operations teams, facility IT staff, system administrators, patient-safety reviewers, and managers responsible for incident response and remediation.

The prototype is informed by public GAO and VA Office of Inspector General reports describing challenges involving EHR performance incidents, system changes, data management, deployment, and patient-safety oversight. It is not a reproduction of the VA's proprietary production system and does not store real patient health information.

## 2. Core problem

An EHR performance incident can affect multiple facilities and system components, involve multiple responsible parties, require trouble tickets and configuration changes, and potentially be related to a patient-safety event. If these records are stored independently or in a flat spreadsheet-style structure, the organization may have difficulty determining:

- which facilities were affected;
- who was responsible for response and remediation;
- whether a configuration change contributed to the incident;
- whether a patient-safety event may be related; and
- whether corrective actions were completed.

The proposed database provides structured relationships that support incident traceability, data-quality reporting, and patient-safety follow-up.

## 3. Functional requirements

### FR-1: Manage EHR systems and components

The system shall store EHR systems and their components, including system type, vendor, version, status, component type, and description.

### FR-2: Register performance incidents

The system shall create and maintain incidents with a title, description, reported time, start time, end time, resolution time, priority, status, and patient-care-impact indicator.

### FR-3: Classify incidents

The system shall allow an incident to have one or more incident types through an associative relationship.

### FR-4: Track affected facilities

The system shall allow an incident to affect one or more facilities and shall preserve a description of the impact on each facility.

### FR-5: Track responsibility

The system shall assign responsible parties and roles to incidents over time, including current and historical assignments.

### FR-6: Track operational response

The system shall associate trouble tickets, configuration changes, root-cause analyses, and remediation actions with incidents.

### FR-7: Track patient-safety relationships

The system shall link incidents to patient-safety events and preserve the relationship type, evidence description, confidence level, reviewer, and review time.

### FR-8: Produce management reports

The system shall produce reports showing unresolved incidents, affected facilities, safety-event relationships, root causes, remediation status, and incident resolution time.

### FR-9: Preserve status history

The system shall record incident-status transitions, including the previous status, new status, timestamp, and database user responsible for the change.

### FR-10: Support controlled incident intake

The system shall support a stored procedure that registers an incident and its required relationships as one multi-step transaction.

## 4. Business rules and database constraints

1. Every incident must reference an existing EHR system.
2. An incident priority must be `Critical`, `High`, `Medium`, or `Low`.
3. An incident status must be `Reported`, `Investigating`, `Mitigated`, `Resolved`, or `Closed`.
4. An incident end time cannot occur before its start time.
5. A resolution time cannot occur before the incident was reported.
6. An incident may have many types, facilities, parties, changes, and safety events.
7. A type, facility, configuration change, or safety-event relationship cannot be duplicated for the same incident.
8. A responsibility assignment must reference an existing incident and responsible party.
9. A responsibility assignment's end time cannot occur before its start time.
10. A ticket closing time cannot occur before its opening time.
11. A configuration change approval or implementation time cannot occur before its request time.
12. A remediation completion date cannot occur before its due date.
13. A patient-safety severity must be `Critical`, `High`, `Medium`, or `Low`.
14. An incident cannot be closed until at least one associated remediation action is completed.
15. A status change from one incident status to another must be recorded in status history.
16. The `responsible_party` supertype has disjoint, partial subtypes: `va_party` and `external_party`.

## 5. Non-functional requirements

- The database shall be implemented in PostgreSQL.
- The schema shall be normalized to at least Third Normal Form.
- The implementation shall support at least 100,000 transactional incidents and at least 1,000 reference records.
- The project shall use executable SQL scripts that can be run in a documented order.
- The prototype shall support index-based performance testing with `EXPLAIN ANALYZE`.
- The database shall use synthetic data only and shall not contain real veteran or patient information.

## 6. Success criteria

The prototype is successful if a user can register an incident, connect it to the relevant system and facility, assign responsibility, associate operational response records, link a potential patient-safety event, and retrieve the complete traceability record through a view or analytical query. The project must also demonstrate measurable execution-plan and latency differences for selected queries before and after optimization.
