--RUN FIRST
SET search_path TO va_ehr_tracking, public;

-- 1. Show incidents with their affected facilities.
SELECT
    i.incident_id,
    i.incident_title,
    i.priority,
    i.incident_status,
    f.facility_name,
    i.start_time,
    i.resolved_at
FROM performance_incident AS i
JOIN incident_facility AS inf
    ON inf.incident_id = i.incident_id
JOIN facility AS f
    ON f.facility_id = inf.facility_id
ORDER BY i.start_time DESC;

--THIS ONE IS BEST
-- 2. Identify incidents linked to patient-safety events.
SELECT
    i.incident_id,
    i.incident_title,
    pse.safety_event_id,
    pse.event_category,
    pse.severity,
    isl.relationship_type,
    isl.confidence_level
FROM performance_incident AS i
JOIN incident_safety_link AS isl
    ON isl.incident_id = i.incident_id
JOIN patient_safety_event AS pse
    ON pse.safety_event_id = isl.safety_event_id
ORDER BY pse.severity, pse.event_date;

-- 3. Calculate incident resolution time in hours.
SELECT
    incident_id,
    incident_title,
    ROUND(
        EXTRACT(EPOCH FROM (resolved_at - reported_at)) / 3600.0,
        2
    ) AS resolution_hours
FROM performance_incident
WHERE resolved_at IS NOT NULL
ORDER BY resolution_hours DESC;

-- 4. Count configuration changes by status and priority.
SELECT
    change_status,
    change_priority,
    COUNT(*) AS change_request_count
FROM configuration_change
GROUP BY change_status, change_priority
ORDER BY change_status, change_priority;

-- 5. Show unresolved incidents requiring attention.
SELECT
    incident_id,
    incident_title,
    priority,
    incident_status,
    patient_care_impact,
    reported_at
FROM performance_incident
WHERE incident_status NOT IN ('Resolved', 'Closed')
ORDER BY
    CASE priority
        WHEN 'Critical' THEN 1
        WHEN 'High' THEN 2
        WHEN 'Medium' THEN 3
        ELSE 4
    END,
    reported_at;

--SECOND BEST
-- 6. Show an incident's root cause and remediation actions.
SELECT
    i.incident_id,
    i.incident_title,
    r.root_cause_summary,
    a.action_type,
    a.action_description,
    a.action_status
FROM performance_incident AS i
LEFT JOIN root_cause_analysis AS r
    ON r.incident_id = i.incident_id
LEFT JOIN remediation_action AS a
    ON a.incident_id = i.incident_id
ORDER BY i.incident_id;
