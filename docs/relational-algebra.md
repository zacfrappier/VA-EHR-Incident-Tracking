# Relational Algebra for Optimization Queries

The project uses two multi-table reporting queries for optimization analysis. The expressions below describe the logical operations before PostgreSQL chooses a physical execution plan.

## Query A: urgent unresolved incidents by facility

SQL purpose:

> Find the number of critical incidents currently under investigation for each affected facility.

### Relations and selections

Let:

- `I` = `performance_incident`
- `IF` = `incident_facility`
- `F` = `facility`

First select incidents that meet the filter:

```text
I1 = σ incident_status = 'Investigating' AND priority = 'Critical' (I)
```

Join the selected incidents to their incident-facility relationships:

```text
J1 = I1 ⋈ I.incident_id = IF.incident_id IF
```

Join the result to facility information:

```text
J2 = J1 ⋈ IF.facility_id = F.facility_id F
```

Group by facility and count matching incidents:

```text
ResultA = γ facility_name; COUNT(incident_id) → urgent_unresolved_incidents (J2)
```

The query is implemented in `sql/11_optimization_benchmarks.sql` and is tested before and after indexes on incident status/priority and facility relationships.

## Query B: patient-safety events connected to incidents

SQL purpose:

> Count high- and critical-severity safety events linked to incidents during a selected date range.

Let:

- `P` = `patient_safety_event`
- `ISL` = `incident_safety_link`
- `I` = `performance_incident`

Select safety events in the benchmark date range and severity set:

```text
P1 = σ event_date >= '2024-01-01'
     AND event_date < '2024-01-15'
     AND severity ∈ {'Critical', 'High'} (P)
```

Join safety events to their incident links:

```text
J3 = P1 ⋈ P.safety_event_id = ISL.safety_event_id ISL
```

Join the linked records to incidents:

```text
J4 = J3 ⋈ ISL.incident_id = I.incident_id I
```

Group by category and severity:

```text
ResultB = γ event_category, severity;
           COUNT(*) → linked_incident_count (J4)
```

The query is tested before and after indexes on safety-event date/severity and the reverse safety-event link.

## Optimization interpretation

Relational algebra describes the required result but does not dictate whether PostgreSQL should use a sequential scan, index scan, hash join, nested-loop join, or another physical strategy. `EXPLAIN ANALYZE` is used to compare the physical plans and measured execution times before and after indexing.
