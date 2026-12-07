SET search_path TO va_ehr_tracking, public;

-- Multi-step transactional procedure for registering a new incident.
-- Execute CALL outside an explicit BEGIN/COMMIT block so the procedure can
-- commit its successful transaction.
CREATE OR REPLACE PROCEDURE sp_register_incident(
    IN p_ehr_system_id BIGINT,
    IN p_incident_type_id BIGINT,
    IN p_facility_id BIGINT,
    IN p_responsible_party_id BIGINT,
    IN p_incident_title VARCHAR(200),
    IN p_incident_description TEXT,
    IN p_priority VARCHAR(20),
    IN p_ticket_number VARCHAR(75)
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_incident_id BIGINT;
    v_now TIMESTAMPTZ := CURRENT_TIMESTAMP;
BEGIN
    -- Validation failures roll back the current CALL transaction before the
    -- exception is raised. Unexpected SQL errors also roll back the CALL
    -- transaction when the exception propagates to PostgreSQL.
    IF NULLIF(BTRIM(p_incident_title), '') IS NULL THEN
        ROLLBACK;
        RAISE EXCEPTION 'Incident title is required';
    END IF;

    IF p_priority NOT IN ('Critical', 'High', 'Medium', 'Low') THEN
        ROLLBACK;
        RAISE EXCEPTION 'Invalid incident priority: %', p_priority;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM ehr_system WHERE ehr_system_id = p_ehr_system_id)
       OR NOT EXISTS (SELECT 1 FROM incident_type WHERE incident_type_id = p_incident_type_id)
       OR NOT EXISTS (SELECT 1 FROM facility WHERE facility_id = p_facility_id)
       OR NOT EXISTS (SELECT 1 FROM responsible_party WHERE party_id = p_responsible_party_id) THEN
        ROLLBACK;
        RAISE EXCEPTION 'One or more referenced IDs do not exist';
    END IF;

    INSERT INTO performance_incident (
        ehr_system_id,
        incident_title,
        incident_description,
        reported_at,
        start_time,
        priority,
        incident_status,
        patient_care_impact
    )
    VALUES (
        p_ehr_system_id,
        p_incident_title,
        p_incident_description,
        v_now,
        v_now,
        p_priority,
        'Reported',
        FALSE
    )
    RETURNING incident_id INTO v_incident_id;

    INSERT INTO incident_type_assignment (incident_id, incident_type_id)
    VALUES (v_incident_id, p_incident_type_id);

    INSERT INTO incident_facility (
        incident_id,
        facility_id,
        facility_impact_description
    )
    VALUES (
        v_incident_id,
        p_facility_id,
        'Facility linked during incident intake.'
    );

    INSERT INTO incident_responsibility (
        incident_id,
        party_id,
        responsibility_role,
        start_time,
        is_current
    )
    VALUES (
        v_incident_id,
        p_responsible_party_id,
        'Incident Owner',
        v_now,
        TRUE
    );

    INSERT INTO trouble_ticket (
        incident_id,
        ticket_number,
        opened_at,
        ticket_status
    )
    VALUES (
        v_incident_id,
        p_ticket_number,
        v_now,
        'Open'
    );

    COMMIT;
    RAISE NOTICE 'Incident % registered successfully', v_incident_id;
END;
$$;
