SET search_path TO va_ehr_tracking, public;

-- All records in this file are synthetic demonstration data.

INSERT INTO facility (facility_name, facility_type, location, visn)
VALUES
    ('Example Central VA Medical Center', 'Medical Center', 'Example City, USA', 'VISN-01'),
    ('Example Community Outpatient Clinic', 'Outpatient Clinic', 'Example County, USA', 'VISN-01')
ON CONFLICT (facility_name, location) DO NOTHING;

INSERT INTO system_component (ehr_system_id, component_name, component_type, description)
SELECT s.ehr_system_id, v.component_name, v.component_type, v.description
FROM ehr_system AS s
JOIN (VALUES
    ('Medication Alerting', 'Clinical Module', 'Synthetic medication-alert component.'),
    ('Referral Management', 'Clinical Workflow', 'Synthetic referral-management component.'),
    ('Reporting Interface', 'Data Interface', 'Synthetic reporting data interface.')
) AS v(component_name, component_type, description)
    ON TRUE
WHERE s.system_name = 'Federal EHR'
ON CONFLICT (ehr_system_id, component_name) DO NOTHING;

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
    s.ehr_system_id,
    'Synthetic referral interface delay',
    'Synthetic incident demonstrating a referral exchange delay.',
    TIMESTAMPTZ '2026-01-15 08:10:00-08',
    TIMESTAMPTZ '2026-01-15 08:00:00-08',
    TIMESTAMPTZ '2026-01-15 11:30:00-08',
    TIMESTAMPTZ '2026-01-15 12:00:00-08',
    'High',
    'Resolved',
    TRUE
FROM ehr_system AS s
WHERE s.system_name = 'Federal EHR'
  AND NOT EXISTS (
      SELECT 1
      FROM performance_incident
      WHERE incident_title = 'Synthetic referral interface delay'
  );

INSERT INTO incident_type_assignment (incident_id, incident_type_id)
SELECT i.incident_id, t.incident_type_id
FROM performance_incident AS i
JOIN incident_type AS t
    ON t.type_name IN ('Data Synchronization Failure', 'Interface Failure')
WHERE i.incident_title = 'Synthetic referral interface delay'
ON CONFLICT DO NOTHING;

INSERT INTO incident_facility (incident_id, facility_id, facility_impact_description)
SELECT i.incident_id, f.facility_id, 'Synthetic delay affecting referral workflow.'
FROM performance_incident AS i
JOIN facility AS f
    ON f.facility_name IN (
        'Example Central VA Medical Center',
        'Example Community Outpatient Clinic'
    )
WHERE i.incident_title = 'Synthetic referral interface delay'
ON CONFLICT DO NOTHING;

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
    'Primary incident owner',
    i.start_time,
    FALSE
FROM performance_incident AS i
JOIN responsible_party AS p
    ON p.party_name = 'Oracle Health'
WHERE i.incident_title = 'Synthetic referral interface delay'
ON CONFLICT DO NOTHING;

INSERT INTO trouble_ticket (
    incident_id,
    ticket_number,
    opened_at,
    closed_at,
    ticket_status,
    resolution_description
)
SELECT
    incident_id,
    'SYN-TICKET-0001',
    reported_at,
    resolved_at,
    'Closed',
    'Synthetic interface retry and validation completed.'
FROM performance_incident
WHERE incident_title = 'Synthetic referral interface delay'
ON CONFLICT (ticket_number) DO NOTHING;

INSERT INTO configuration_change (
    requested_by_party_id,
    change_title,
    change_description,
    requested_at,
    change_priority,
    change_status,
    approved_at,
    implemented_at,
    patient_safety_impact
)
SELECT
    p.party_id,
    'Synthetic referral retry configuration',
    'Synthetic configuration change to improve referral-message retry handling.',
    TIMESTAMPTZ '2026-01-16 09:00:00-08',
    'High',
    'Implemented',
    TIMESTAMPTZ '2026-01-17 09:00:00-08',
    TIMESTAMPTZ '2026-01-20 09:00:00-08',
    TRUE
FROM responsible_party AS p
WHERE p.party_name = 'Department of Veterans Affairs'
  AND NOT EXISTS (
      SELECT 1
      FROM configuration_change
      WHERE change_title = 'Synthetic referral retry configuration'
  );

INSERT INTO incident_change_link (
    incident_id,
    change_request_id,
    relationship_type,
    evidence_description
)
SELECT
    i.incident_id,
    c.change_request_id,
    'Resolved',
    'Synthetic demonstration relationship.'
FROM performance_incident AS i
JOIN configuration_change AS c
    ON c.change_title = 'Synthetic referral retry configuration'
WHERE i.incident_title = 'Synthetic referral interface delay'
ON CONFLICT DO NOTHING;

INSERT INTO root_cause_analysis (
    incident_id,
    analyst_party_id,
    analysis_date,
    root_cause_summary,
    contributing_factors,
    confidence_level
)
SELECT
    i.incident_id,
    p.party_id,
    TIMESTAMPTZ '2026-01-16 14:00:00-08',
    'Synthetic interface retry defect.',
    'Synthetic processing backlog and incomplete monitoring.',
    'High'
FROM performance_incident AS i
JOIN responsible_party AS p
    ON p.party_name = 'Department of Veterans Affairs'
WHERE i.incident_title = 'Synthetic referral interface delay';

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
    'Add synthetic monitoring for referral-message queue depth.',
    DATE '2026-01-23',
    DATE '2026-01-23',
    'Completed'
FROM performance_incident AS i
JOIN responsible_party AS p
    ON p.party_name = 'Oracle Health'
WHERE i.incident_title = 'Synthetic referral interface delay';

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
VALUES (
    'SYN-CASE-0001',
    DATE '2026-01-15',
    'Delayed Referral Processing',
    'Medium',
    'Synthetic patient-safety event associated with delayed referral processing.',
    'No confirmed patient harm in synthetic scenario.',
    TIMESTAMPTZ '2026-01-15 13:00:00-08',
    'Closed'
)
ON CONFLICT (anonymous_case_reference) DO NOTHING;

INSERT INTO incident_safety_link (
    incident_id,
    safety_event_id,
    relationship_type,
    evidence_description,
    confidence_level,
    reviewed_by_party_id,
    reviewed_at
)
SELECT
    i.incident_id,
    s.safety_event_id,
    'Associated with',
    'Synthetic demonstration relationship based on incident timing and workflow impact.',
    'Medium',
    p.party_id,
    TIMESTAMPTZ '2026-01-16 15:00:00-08'
FROM performance_incident AS i
JOIN patient_safety_event AS s
    ON s.anonymous_case_reference = 'SYN-CASE-0001'
JOIN responsible_party AS p
    ON p.party_name = 'Department of Veterans Affairs'
WHERE i.incident_title = 'Synthetic referral interface delay'
ON CONFLICT DO NOTHING;
