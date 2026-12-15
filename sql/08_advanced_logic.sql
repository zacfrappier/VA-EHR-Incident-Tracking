SET search_path TO va_ehr_tracking, public;

-- Complex reporting view: one row per incident with related systems,
-- facilities, safety events, and remediation status.
CREATE OR REPLACE VIEW vw_incident_traceability AS
WITH facility_summary AS (
    SELECT
        inf.incident_id,
        STRING_AGG(DISTINCT f.facility_name, ', ' ORDER BY f.facility_name) AS affected_facilities,
        COUNT(DISTINCT f.facility_id) AS affected_facility_count
    FROM incident_facility AS inf
    JOIN facility AS f
        ON f.facility_id = inf.facility_id
    GROUP BY inf.incident_id
),
safety_summary AS (
    SELECT
        isl.incident_id,
        COUNT(DISTINCT pse.safety_event_id) AS safety_event_count,
        MAX(pse.severity) AS highest_safety_severity,
        STRING_AGG(DISTINCT pse.event_category, ', ' ORDER BY pse.event_category) AS safety_categories
    FROM incident_safety_link AS isl
    JOIN patient_safety_event AS pse
        ON pse.safety_event_id = isl.safety_event_id
    GROUP BY isl.incident_id
),
remediation_summary AS (
    SELECT
        ra.incident_id,
        COUNT(*) AS remediation_action_count,
        COUNT(*) FILTER (WHERE ra.action_status = 'Completed') AS completed_action_count,
        MIN(ra.due_date) FILTER (WHERE ra.action_status NOT IN ('Completed', 'Cancelled')) AS next_due_date
    FROM remediation_action AS ra
    GROUP BY ra.incident_id
)
SELECT
    i.incident_id,
    i.incident_title,
    es.system_name,
    i.priority,
    i.incident_status,
    i.patient_care_impact,
    i.reported_at,
    i.resolved_at,
    fs.affected_facilities,
    COALESCE(fs.affected_facility_count, 0) AS affected_facility_count,
    COALESCE(ss.safety_event_count, 0) AS safety_event_count,
    ss.highest_safety_severity,
    ss.safety_categories,
    COALESCE(rs.remediation_action_count, 0) AS remediation_action_count,
    COALESCE(rs.completed_action_count, 0) AS completed_action_count,
    rs.next_due_date
FROM performance_incident AS i
JOIN ehr_system AS es
    ON es.ehr_system_id = i.ehr_system_id
LEFT JOIN facility_summary AS fs
    ON fs.incident_id = i.incident_id
LEFT JOIN safety_summary AS ss
    ON ss.incident_id = i.incident_id
LEFT JOIN remediation_summary AS rs
    ON rs.incident_id = i.incident_id;

-- Complex trigger: audit status transitions and enforce a business rule
-- that an incident cannot be closed without a completed remediation action.
CREATE OR REPLACE FUNCTION fn_audit_incident_status()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.incident_status IN ('Resolved', 'Closed')
       AND NEW.resolved_at IS NULL THEN
        NEW.resolved_at := COALESCE(NEW.end_time, CURRENT_TIMESTAMP);
    END IF;

    IF NEW.incident_status = 'Closed'
       AND NOT EXISTS (
           SELECT 1
           FROM remediation_action AS ra
           WHERE ra.incident_id = NEW.incident_id
             AND ra.action_status = 'Completed'
       ) THEN
        RAISE EXCEPTION
            'Incident % cannot be closed until at least one remediation action is completed',
            NEW.incident_id;
    END IF;

    IF TG_OP = 'UPDATE'
       AND OLD.incident_status IS DISTINCT FROM NEW.incident_status THEN
        INSERT INTO incident_status_history (
            incident_id,
            old_status,
            new_status,
            changed_at,
            changed_by
        )
        VALUES (
            NEW.incident_id,
            OLD.incident_status,
            NEW.incident_status,
            CURRENT_TIMESTAMP,
            CURRENT_USER
        );
    END IF;

    RETURN NEW;
END;
$$;

--for demonstration
DROP TRIGGER IF EXISTS trg_audit_incident_status ON performance_incident;

CREATE TRIGGER trg_audit_incident_status
BEFORE UPDATE OF incident_status, resolved_at ON performance_incident
FOR EACH ROW
EXECUTE FUNCTION fn_audit_incident_status();
