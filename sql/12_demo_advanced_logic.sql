-- RUN FIRST
SET search_path TO va_ehr_tracking, public;

--RUN SECOND ----- lookup helper function----------------- 
CREATE OR REPLACE FUNCTION fn_demo_ehr_system_id()
RETURNS BIGINT
LANGUAGE SQL
AS $$
    SELECT ehr_system_id
    FROM ehr_system
    WHERE system_name = 'Federal EHR';
$$;

CREATE OR REPLACE FUNCTION fn_demo_incident_type_id()
RETURNS BIGINT
LANGUAGE SQL
AS $$
    SELECT incident_type_id
    FROM incident_type
    WHERE type_name = 'Interface Failure';
$$;

CREATE OR REPLACE FUNCTION fn_demo_facility_id()
RETURNS BIGINT
LANGUAGE SQL
AS $$
    SELECT facility_id
    FROM facility
    ORDER BY facility_id
    LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION fn_demo_party_id()
RETURNS BIGINT
LANGUAGE SQL
AS $$
    SELECT party_id
    FROM responsible_party
    WHERE party_name = 'Department of Veterans Affairs';
$$;

-- The procedure performs a multi-step incident intake and commits it.
-- this will cause the trigger to, well, trigger. 
-- can change DEMO-CALL-00#
CALL sp_register_incident(
    fn_demo_ehr_system_id(),
    fn_demo_incident_type_id(),
    fn_demo_facility_id(),
    fn_demo_party_id(),
    'Demonstration incident created by stored procedure',
    'Demonstration record used to show multi-step transactional intake.',
    'High',
    'DEMO-CALL-001'
);

-- Show the row assembled by the complex view.
-- Look at 'New Status'
SELECT *
FROM vw_incident_traceability
WHERE incident_title = 'Demonstration incident created by stored procedure';

-- Demonstrate the status-audit trigger.
-- 'Status' attribute should be updated
UPDATE performance_incident
SET incident_status = 'Investigating'
WHERE incident_title = 'Demonstration incident created by stored procedure';

SELECT
    h.incident_id,
    i.incident_title,
    h.old_status,
    h.new_status,
    h.changed_at,
    h.changed_by
FROM va_ehr_tracking.incident_status_history AS h
JOIN va_ehr_tracking.performance_incident AS i
    ON i.incident_id = h.incident_id
WHERE i.incident_title LIKE
    'Demonstration incident created by stored procedure%'
ORDER BY h.changed_at, h.incident_id;
