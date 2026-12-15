-- this reduce amount of code, 
--instead of va_ehr_tracking.<tableName>
-- just use <tableName>
SET search_path TO va_ehr_tracking, public;

CREATE TABLE facility (
    facility_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    facility_name VARCHAR(150) NOT NULL,
    facility_type VARCHAR(50) NOT NULL,
    location VARCHAR(150) NOT NULL,
    visn VARCHAR(20),
    CONSTRAINT uq_facility_name_location UNIQUE (facility_name, location)
);

CREATE TABLE ehr_system (
    ehr_system_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    system_name VARCHAR(150) NOT NULL UNIQUE,
    system_type VARCHAR(75) NOT NULL,
    vendor VARCHAR(150),
    version VARCHAR(50),
    system_status VARCHAR(30) NOT NULL DEFAULT 'Active',
    CONSTRAINT chk_ehr_system_status
        CHECK (system_status IN ('Active', 'Legacy', 'Retired', 'Planned'))
);

CREATE TABLE system_component (
    component_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ehr_system_id BIGINT NOT NULL,
    component_name VARCHAR(150) NOT NULL,
    component_type VARCHAR(75) NOT NULL,
    description TEXT,
    CONSTRAINT fk_component_system
        FOREIGN KEY (ehr_system_id)
        REFERENCES ehr_system (ehr_system_id),
    CONSTRAINT uq_component_per_system
        UNIQUE (ehr_system_id, component_name)
);

CREATE TABLE incident_type (
    incident_type_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    type_name VARCHAR(75) NOT NULL UNIQUE,
    type_description TEXT
);

CREATE TABLE responsible_party (
    party_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    party_name VARCHAR(150) NOT NULL UNIQUE,
    party_type VARCHAR(75) NOT NULL,
    contact_information VARCHAR(255)
);

CREATE TABLE performance_incident (
    incident_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ehr_system_id BIGINT NOT NULL,
    incident_title VARCHAR(200) NOT NULL,
    incident_description TEXT NOT NULL,
    reported_at TIMESTAMPTZ NOT NULL,
    start_time TIMESTAMPTZ NOT NULL,
    end_time TIMESTAMPTZ,
    resolved_at TIMESTAMPTZ,
    priority VARCHAR(20) NOT NULL,
    incident_status VARCHAR(30) NOT NULL DEFAULT 'Reported',
    patient_care_impact BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT fk_incident_system
        FOREIGN KEY (ehr_system_id)
        REFERENCES ehr_system (ehr_system_id),
    CONSTRAINT chk_incident_priority
        CHECK (priority IN ('Critical', 'High', 'Medium', 'Low')),
    CONSTRAINT chk_incident_status
        CHECK (incident_status IN ('Reported', 'Investigating', 'Mitigated', 'Resolved', 'Closed')),
    CONSTRAINT chk_incident_time_order
        CHECK (end_time IS NULL OR end_time >= start_time),
    CONSTRAINT chk_incident_resolution_order
        CHECK (resolved_at IS NULL OR resolved_at >= reported_at)
);

CREATE TABLE incident_type_assignment (
    incident_id BIGINT NOT NULL,
    incident_type_id BIGINT NOT NULL,
    PRIMARY KEY (incident_id, incident_type_id),
    CONSTRAINT fk_assignment_incident
        FOREIGN KEY (incident_id)
        REFERENCES performance_incident (incident_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_assignment_type
        FOREIGN KEY (incident_type_id)
        REFERENCES incident_type (incident_type_id)
);

CREATE TABLE incident_facility (
    incident_id BIGINT NOT NULL,
    facility_id BIGINT NOT NULL,
    facility_impact_description TEXT,
    PRIMARY KEY (incident_id, facility_id),
    CONSTRAINT fk_incident_facility_incident
        FOREIGN KEY (incident_id)
        REFERENCES performance_incident (incident_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_incident_facility_facility
        FOREIGN KEY (facility_id)
        REFERENCES facility (facility_id)
);

CREATE TABLE incident_responsibility (
    incident_id BIGINT NOT NULL,
    party_id BIGINT NOT NULL,
    responsibility_role VARCHAR(75) NOT NULL,
    start_time TIMESTAMPTZ NOT NULL,
    end_time TIMESTAMPTZ,
    is_current BOOLEAN NOT NULL DEFAULT TRUE,
    PRIMARY KEY (incident_id, party_id, start_time),
    CONSTRAINT fk_responsibility_incident
        FOREIGN KEY (incident_id)
        REFERENCES performance_incident (incident_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_responsibility_party
        FOREIGN KEY (party_id)
        REFERENCES responsible_party (party_id),
    CONSTRAINT chk_responsibility_time_order
        CHECK (end_time IS NULL OR end_time >= start_time)
);

CREATE TABLE trouble_ticket (
    ticket_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    incident_id BIGINT NOT NULL,
    ticket_number VARCHAR(75) NOT NULL UNIQUE,
    opened_at TIMESTAMPTZ NOT NULL,
    closed_at TIMESTAMPTZ,
    ticket_status VARCHAR(30) NOT NULL DEFAULT 'Open',
    resolution_description TEXT,
    CONSTRAINT fk_ticket_incident
        FOREIGN KEY (incident_id)
        REFERENCES performance_incident (incident_id)
        ON DELETE CASCADE,
    CONSTRAINT chk_ticket_status
        CHECK (ticket_status IN ('Open', 'Assigned', 'In Progress', 'Resolved', 'Closed')),
    CONSTRAINT chk_ticket_time_order
        CHECK (closed_at IS NULL OR closed_at >= opened_at)
);

CREATE TABLE configuration_change (
    change_request_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    requested_by_party_id BIGINT,
    change_title VARCHAR(200) NOT NULL,
    change_description TEXT NOT NULL,
    requested_at TIMESTAMPTZ NOT NULL,
    change_priority VARCHAR(20) NOT NULL,
    change_status VARCHAR(30) NOT NULL DEFAULT 'Submitted',
    approved_at TIMESTAMPTZ,
    implemented_at TIMESTAMPTZ,
    patient_safety_impact BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT fk_change_requester
        FOREIGN KEY (requested_by_party_id)
        REFERENCES responsible_party (party_id),
    CONSTRAINT chk_change_priority
        CHECK (change_priority IN ('Critical', 'High', 'Medium', 'Low')),
    CONSTRAINT chk_change_status
        CHECK (change_status IN ('Submitted', 'Under Review', 'Approved', 'Rejected', 'Implemented', 'Cancelled')),
    CONSTRAINT chk_change_approval_order
        CHECK (approved_at IS NULL OR approved_at >= requested_at),
    CONSTRAINT chk_change_implementation_order
        CHECK (implemented_at IS NULL OR implemented_at >= requested_at)
);

CREATE TABLE incident_change_link (
    incident_id BIGINT NOT NULL,
    change_request_id BIGINT NOT NULL,
    relationship_type VARCHAR(75) NOT NULL,
    evidence_description TEXT,
    PRIMARY KEY (incident_id, change_request_id),
    CONSTRAINT fk_change_link_incident
        FOREIGN KEY (incident_id)
        REFERENCES performance_incident (incident_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_change_link_request
        FOREIGN KEY (change_request_id)
        REFERENCES configuration_change (change_request_id)
        ON DELETE CASCADE
);

CREATE TABLE root_cause_analysis (
    analysis_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    incident_id BIGINT NOT NULL,
    analyst_party_id BIGINT,
    analysis_date TIMESTAMPTZ NOT NULL,
    root_cause_summary TEXT NOT NULL,
    contributing_factors TEXT,
    confidence_level VARCHAR(20),
    CONSTRAINT fk_analysis_incident
        FOREIGN KEY (incident_id)
        REFERENCES performance_incident (incident_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_analysis_analyst
        FOREIGN KEY (analyst_party_id)
        REFERENCES responsible_party (party_id),
    CONSTRAINT chk_analysis_confidence
        CHECK (confidence_level IS NULL OR confidence_level IN ('High', 'Medium', 'Low'))
);

CREATE TABLE remediation_action (
    action_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    incident_id BIGINT NOT NULL,
    assigned_party_id BIGINT,
    action_type VARCHAR(50) NOT NULL,
    action_description TEXT NOT NULL,
    due_date DATE,
    completion_date DATE,
    action_status VARCHAR(30) NOT NULL DEFAULT 'Open',
    CONSTRAINT fk_action_incident
        FOREIGN KEY (incident_id)
        REFERENCES performance_incident (incident_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_action_party
        FOREIGN KEY (assigned_party_id)
        REFERENCES responsible_party (party_id),
    CONSTRAINT chk_action_status
        CHECK (action_status IN ('Open', 'In Progress', 'Completed', 'Deferred', 'Cancelled')),
    CONSTRAINT chk_action_date_order
        CHECK (completion_date IS NULL OR due_date IS NULL OR completion_date >= due_date)
);

CREATE TABLE patient_safety_event (
    safety_event_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    anonymous_case_reference VARCHAR(75) NOT NULL UNIQUE,
    event_date DATE NOT NULL,
    event_category VARCHAR(100) NOT NULL,
    severity VARCHAR(20) NOT NULL,
    description TEXT NOT NULL,
    outcome TEXT,
    reported_at TIMESTAMPTZ NOT NULL,
    safety_event_status VARCHAR(30) NOT NULL DEFAULT 'Reported',
    CONSTRAINT chk_safety_severity
        CHECK (severity IN ('Critical', 'High', 'Medium', 'Low')),
    CONSTRAINT chk_safety_status
        CHECK (safety_event_status IN ('Reported', 'Under Review', 'Validated', 'Closed'))
);

CREATE TABLE incident_safety_link (
    incident_id BIGINT NOT NULL,
    safety_event_id BIGINT NOT NULL,
    relationship_type VARCHAR(75) NOT NULL,
    evidence_description TEXT,
    confidence_level VARCHAR(20),
    reviewed_by_party_id BIGINT,
    reviewed_at TIMESTAMPTZ,
    PRIMARY KEY (incident_id, safety_event_id),
    CONSTRAINT fk_safety_link_incident
        FOREIGN KEY (incident_id)
        REFERENCES performance_incident (incident_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_safety_link_event
        FOREIGN KEY (safety_event_id)
        REFERENCES patient_safety_event (safety_event_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_safety_link_reviewer
        FOREIGN KEY (reviewed_by_party_id)
        REFERENCES responsible_party (party_id),
    CONSTRAINT chk_safety_link_confidence
        CHECK (confidence_level IS NULL OR confidence_level IN ('High', 'Medium', 'Low'))
);
