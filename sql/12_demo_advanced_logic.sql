SET search_path TO va_ehr_tracking, public;

-- Optional demonstration script. Run after scripts 01-09.
-- The procedure performs a multi-step incident intake and commits it.
CALL sp_register_incident(
    (SELECT ehr_system_id FROM ehr_system WHERE system_name = 'Federal EHR'),
    (SELECT incident_type_id FROM incident_type WHERE type_name = 'Interface Failure'),
    (SELECT facility_id FROM facility ORDER BY facility_id LIMIT 1),
    (SELECT party_id FROM responsible_party WHERE party_name = 'Department of Veterans Affairs'),
    'Demonstration incident created by stored procedure',
    'Demonstration record used to show multi-step transactional intake.',
    'High',
    'DEMO-CALL-001'
);

-- Show the row assembled by the complex view.
SELECT *
FROM vw_incident_traceability
WHERE incident_title = 'Demonstration incident created by stored procedure';

-- Demonstrate the status-audit trigger.
UPDATE performance_incident
SET incident_status = 'Investigating'
WHERE incident_title = 'Demonstration incident created by stored procedure';

SELECT
    incident_id,
    old_status,
    new_status,
    changed_at,
    changed_by
FROM incident_status_history
WHERE incident_id = (
    SELECT incident_id
    FROM performance_incident
    WHERE incident_title = 'Demonstration incident created by stored procedure'
);
