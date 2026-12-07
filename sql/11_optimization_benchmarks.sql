SET search_path TO va_ehr_tracking, public;

-- Run this file after sql/07_generate_large_dataset.sql.
-- Capture each EXPLAIN ANALYZE result in results/ before and after applying
-- the indexes. The exact plan chosen depends on PostgreSQL statistics and
-- hardware, so the measured plans are the evidence for the final report.

-- ================================================================
-- Query A: urgent unresolved incidents by facility
-- ================================================================

-- BEFORE: remove the indexes being tested.
DROP INDEX IF EXISTS idx_incident_status_priority;
DROP INDEX IF EXISTS idx_incident_facility_facility;

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT
    f.facility_name,
    COUNT(*) AS urgent_unresolved_incidents
FROM performance_incident AS i
JOIN incident_facility AS inf
    ON inf.incident_id = i.incident_id
JOIN facility AS f
    ON f.facility_id = inf.facility_id
WHERE i.incident_status = 'Investigating'
  AND i.priority = 'Critical'
GROUP BY f.facility_name
ORDER BY urgent_unresolved_incidents DESC;

-- AFTER: restore indexes supporting the filter and facility join.
CREATE INDEX IF NOT EXISTS idx_incident_status_priority
    ON performance_incident (incident_status, priority);

CREATE INDEX IF NOT EXISTS idx_incident_facility_facility
    ON incident_facility (facility_id);

ANALYZE performance_incident;
ANALYZE incident_facility;

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT
    f.facility_name,
    COUNT(*) AS urgent_unresolved_incidents
FROM performance_incident AS i
JOIN incident_facility AS inf
    ON inf.incident_id = i.incident_id
JOIN facility AS f
    ON f.facility_id = inf.facility_id
WHERE i.incident_status = 'Investigating'
  AND i.priority = 'Critical'
GROUP BY f.facility_name
ORDER BY urgent_unresolved_incidents DESC;

-- ================================================================
-- Query B: safety events connected to EHR incidents
-- ================================================================

-- BEFORE: remove the indexes being tested.
DROP INDEX IF EXISTS idx_safety_event_date_severity;
DROP INDEX IF EXISTS idx_incident_safety_link_safety;

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT
    pse.event_category,
    pse.severity,
    COUNT(*) AS linked_incident_count
FROM patient_safety_event AS pse
JOIN incident_safety_link AS isl
    ON isl.safety_event_id = pse.safety_event_id
JOIN performance_incident AS i
    ON i.incident_id = isl.incident_id
WHERE pse.event_date >= DATE '2024-01-01'
  AND pse.event_date < DATE '2024-01-15'
  AND pse.severity IN ('Critical', 'High')
GROUP BY pse.event_category, pse.severity
ORDER BY linked_incident_count DESC;

-- AFTER: add indexes supporting the date/severity filter and reverse link.
CREATE INDEX IF NOT EXISTS idx_safety_event_date_severity
    ON patient_safety_event (event_date, severity);

CREATE INDEX IF NOT EXISTS idx_incident_safety_link_safety
    ON incident_safety_link (safety_event_id);

ANALYZE patient_safety_event;
ANALYZE incident_safety_link;

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT
    pse.event_category,
    pse.severity,
    COUNT(*) AS linked_incident_count
FROM patient_safety_event AS pse
JOIN incident_safety_link AS isl
    ON isl.safety_event_id = pse.safety_event_id
JOIN performance_incident AS i
    ON i.incident_id = isl.incident_id
WHERE pse.event_date >= DATE '2024-01-01'
  AND pse.event_date < DATE '2024-01-15'
  AND pse.severity IN ('Critical', 'High')
GROUP BY pse.event_category, pse.severity
ORDER BY linked_incident_count DESC;
