SET search_path TO va_ehr_tracking, public;

-- Reproducible synthetic data for Track A scale and index testing.
-- This file does not use real veteran or patient information.

-- 1. Generate at least 1,000 reference rows.
INSERT INTO facility (facility_name, facility_type, location, visn)
SELECT
    'Generated VA Facility ' || LPAD(g.n::TEXT, 4, '0'),
    CASE g.n % 4
        WHEN 0 THEN 'Medical Center'
        WHEN 1 THEN 'Community Clinic'
        WHEN 2 THEN 'Outpatient Clinic'
        ELSE 'Specialty Center'
    END,
    'Synthetic Region ' || ((g.n - 1) % 50 + 1),
    'VISN-' || LPAD(((g.n - 1) % 20 + 1)::TEXT, 2, '0')
FROM generate_series(1, 1000) AS g(n)
ON CONFLICT (facility_name, location) DO NOTHING;

INSERT INTO responsible_party (party_name, party_type, contact_information)
SELECT
    'Generated Responsible Party ' || LPAD(g.n::TEXT, 4, '0'),
    CASE g.n % 3
        WHEN 0 THEN 'VA Operations'
        WHEN 1 THEN 'Facility IT'
        ELSE 'External Vendor'
    END,
    'synthetic-contact-' || g.n || '@example.invalid'
FROM generate_series(1, 1000) AS g(n)
ON CONFLICT (party_name) DO NOTHING;

-- Classify generated parties under the responsible_party supertype.
INSERT INTO va_party (party_id, employee_or_unit_identifier, department_name)
SELECT
    p.party_id,
    'VA-UNIT-' || LPAD(SUBSTRING(p.party_name FROM '[0-9]+$'), 4, '0'),
    'Synthetic VA Operations'
FROM responsible_party AS p
WHERE p.party_name LIKE 'Generated Responsible Party %'
  AND p.party_id % 2 = 0
ON CONFLICT (party_id) DO NOTHING;

INSERT INTO external_party (party_id, organization_name, contract_identifier)
SELECT
    p.party_id,
    p.party_name,
    'SYNTH-CONTRACT-' || LPAD(SUBSTRING(p.party_name FROM '[0-9]+$'), 4, '0')
FROM responsible_party AS p
WHERE p.party_name LIKE 'Generated Responsible Party %'
  AND p.party_id % 2 = 1
ON CONFLICT (party_id) DO NOTHING;

-- 2. Generate at least 100,000 transactional performance incidents.
INSERT INTO performance_incident (
    ehr_system_id,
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
SELECT
    (SELECT ehr_system_id FROM ehr_system ORDER BY ehr_system_id LIMIT 1),
    'Generated EHR Incident ' || LPAD(g.n::TEXT, 6, '0'),
    'Synthetic performance incident for reproducible query and index benchmarking.',
    TIMESTAMPTZ '2024-01-01 00:00:00+00' + (g.n % 730) * INTERVAL '1 day',
    TIMESTAMPTZ '2024-01-01 00:00:00+00' + (g.n % 730) * INTERVAL '1 day'
        + (g.n % 1440) * INTERVAL '1 minute',
    CASE
        WHEN g.n % 10 IN (0, 1, 2, 3, 4, 5, 6, 7, 8)
        THEN TIMESTAMPTZ '2024-01-01 00:00:00+00' + (g.n % 730) * INTERVAL '1 day'
            + (g.n % 1440) * INTERVAL '1 minute' + INTERVAL '2 hours'
        ELSE NULL
    END,
    CASE
        WHEN g.n % 10 IN (0, 1, 2, 3, 4, 5, 6, 7, 8)
        THEN TIMESTAMPTZ '2024-01-01 00:00:00+00' + (g.n % 730) * INTERVAL '1 day'
            + (g.n % 1440) * INTERVAL '1 minute' + INTERVAL '2 hours'
        ELSE NULL
    END,
    CASE g.n % 4
        WHEN 0 THEN 'Critical'
        WHEN 1 THEN 'High'
        WHEN 2 THEN 'Medium'
        ELSE 'Low'
    END,
    CASE
        WHEN g.n % 10 IN (0, 1, 2, 3, 4, 5, 6, 7, 8) THEN 'Resolved'
        WHEN g.n % 10 = 9 THEN 'Investigating'
        ELSE 'Reported'
    END,
    g.n % 17 = 0
FROM generate_series(1, 100000) AS g(n)
WHERE NOT EXISTS (
    SELECT 1
    FROM performance_incident AS existing
    WHERE existing.incident_title =
        'Generated EHR Incident ' || LPAD(g.n::TEXT, 6, '0')
);

-- 3. Add relationships so multi-table reporting queries have realistic work.
INSERT INTO incident_facility (incident_id, facility_id, facility_impact_description)
SELECT
    i.incident_id,
    f.facility_id,
    'Synthetic facility impact recorded for scale testing.'
FROM performance_incident AS i
JOIN facility AS f
    ON f.facility_name = 'Generated VA Facility '
        || LPAD((((SUBSTRING(i.incident_title FROM '[0-9]+$')::BIGINT - 1) % 1000) + 1)::TEXT, 4, '0')
WHERE i.incident_title LIKE 'Generated EHR Incident %'
ON CONFLICT (incident_id, facility_id) DO NOTHING;

INSERT INTO incident_type_assignment (incident_id, incident_type_id)
SELECT
    i.incident_id,
    t.incident_type_id
FROM performance_incident AS i
JOIN incident_type AS t
    ON t.type_name = CASE i.incident_id % 5
        WHEN 0 THEN 'Outage'
        WHEN 1 THEN 'Performance Degradation'
        WHEN 2 THEN 'Incomplete Functionality'
        WHEN 3 THEN 'Data Synchronization Failure'
        ELSE 'Interface Failure'
    END
WHERE i.incident_title LIKE 'Generated EHR Incident %'
ON CONFLICT (incident_id, incident_type_id) DO NOTHING;

INSERT INTO incident_responsibility (
    incident_id,
    party_id,
    responsibility_role,
    start_time,
    is_current
)
SELECT
    i.incident_id,
    p.party_id,
    'Incident Owner',
    i.start_time,
    i.incident_status NOT IN ('Resolved', 'Closed')
FROM performance_incident AS i
JOIN responsible_party AS p
    ON p.party_name = 'Generated Responsible Party '
        || LPAD(((i.incident_id - 1) % 1000 + 1)::TEXT, 4, '0')
WHERE i.incident_title LIKE 'Generated EHR Incident %'
ON CONFLICT (incident_id, party_id, start_time) DO NOTHING;

-- 4. Add related patient-safety and remediation records for reporting joins.
INSERT INTO patient_safety_event (
    anonymous_case_reference,
    event_date,
    event_category,
    severity,
    description,
    outcome,
    reported_at,
    safety_event_status
)
SELECT
    'SYNTH-SAFETY-' || LPAD(g.n::TEXT, 6, '0'),
    DATE '2024-01-01' + (g.n % 730),
    CASE g.n % 4
        WHEN 0 THEN 'Delayed Clinical Communication'
        WHEN 1 THEN 'Incomplete Clinical Data'
        WHEN 2 THEN 'Incorrect Routing'
        ELSE 'Access or Availability'
    END,
    CASE g.n % 4
        WHEN 0 THEN 'Critical'
        WHEN 1 THEN 'High'
        WHEN 2 THEN 'Medium'
        ELSE 'Low'
    END,
    'Synthetic patient-safety event for reproducible reporting tests.',
    'Synthetic outcome pending review.',
    TIMESTAMPTZ '2024-01-01 00:00:00+00' + (g.n % 730) * INTERVAL '1 day',
    CASE WHEN g.n % 5 = 0 THEN 'Validated' ELSE 'Under Review' END
FROM generate_series(1, 20000) AS g(n)
ON CONFLICT (anonymous_case_reference) DO NOTHING;

INSERT INTO incident_safety_link (
    incident_id,
    safety_event_id,
    relationship_type,
    evidence_description,
    confidence_level
)
SELECT
    i.incident_id,
    pse.safety_event_id,
    'Potentially Related',
    'Synthetic linkage used to exercise incident-to-safety reporting.',
    CASE i.incident_id % 3
        WHEN 0 THEN 'High'
        WHEN 1 THEN 'Medium'
        ELSE 'Low'
    END
FROM performance_incident AS i
JOIN patient_safety_event AS pse
    ON pse.anonymous_case_reference = 'SYNTH-SAFETY-'
        || LPAD((((SUBSTRING(i.incident_title FROM '[0-9]+$')::BIGINT - 1) % 20000) + 1)::TEXT, 6, '0')
WHERE i.incident_title LIKE 'Generated EHR Incident %'
  AND i.incident_id % 5 = 0
ON CONFLICT (incident_id, safety_event_id) DO NOTHING;

INSERT INTO remediation_action (
    incident_id,
    assigned_party_id,
    action_type,
    action_description,
    due_date,
    completion_date,
    action_status
)
SELECT
    i.incident_id,
    p.party_id,
    'Preventive',
    'Synthetic remediation action for generated incident ' || i.incident_id,
    (i.start_time::DATE + 5),
    CASE WHEN i.incident_id % 3 = 0 THEN (i.start_time::DATE + 5) ELSE NULL END,
    CASE WHEN i.incident_id % 3 = 0 THEN 'Completed' ELSE 'Open' END
FROM performance_incident AS i
JOIN responsible_party AS p
    ON p.party_name = 'Generated Responsible Party '
        || LPAD(((i.incident_id - 1) % 1000 + 1)::TEXT, 4, '0')
WHERE i.incident_title LIKE 'Generated EHR Incident %'
  AND NOT EXISTS (
      SELECT 1
      FROM remediation_action AS existing
      WHERE existing.action_description =
          'Synthetic remediation action for generated incident ' || i.incident_id
  );

ANALYZE facility;
ANALYZE responsible_party;
ANALYZE performance_incident;
ANALYZE incident_facility;
ANALYZE incident_type_assignment;
ANALYZE incident_responsibility;
ANALYZE patient_safety_event;
ANALYZE incident_safety_link;
ANALYZE remediation_action;
