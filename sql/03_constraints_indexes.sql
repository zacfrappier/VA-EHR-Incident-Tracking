SET search_path TO va_ehr_tracking, public;

-- Foreign-key and reporting indexes.
CREATE INDEX idx_system_component_ehr_system
    ON system_component (ehr_system_id);

CREATE INDEX idx_incident_ehr_system
    ON performance_incident (ehr_system_id);

CREATE INDEX idx_incident_status_priority
    ON performance_incident (incident_status, priority);

CREATE INDEX idx_incident_reported_at
    ON performance_incident (reported_at);

CREATE INDEX idx_incident_facility_facility
    ON incident_facility (facility_id);

CREATE INDEX idx_incident_responsibility_party
    ON incident_responsibility (party_id);

CREATE INDEX idx_ticket_incident_status
    ON trouble_ticket (incident_id, ticket_status);

CREATE INDEX idx_change_status_priority
    ON configuration_change (change_status, change_priority);

CREATE INDEX idx_root_cause_incident
    ON root_cause_analysis (incident_id);

CREATE INDEX idx_action_incident_status
    ON remediation_action (incident_id, action_status);

CREATE INDEX idx_safety_event_date_severity
    ON patient_safety_event (event_date, severity);

-- A current incident responsibility should be unique for each incident and role.
CREATE UNIQUE INDEX uq_current_incident_responsibility
    ON incident_responsibility (incident_id, responsibility_role)
    WHERE is_current = TRUE;
