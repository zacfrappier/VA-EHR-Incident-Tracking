SET search_path TO va_ehr_tracking, public;

-- Migration for databases created with the earlier version of
-- 02_create_tables.sql. Run this once before scripts 04 and 07.

CREATE TABLE IF NOT EXISTS va_party (
    party_id BIGINT PRIMARY KEY,
    employee_or_unit_identifier VARCHAR(75) NOT NULL UNIQUE,
    department_name VARCHAR(150),
    CONSTRAINT fk_va_party_supertype
        FOREIGN KEY (party_id)
        REFERENCES responsible_party (party_id)
        ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS external_party (
    party_id BIGINT PRIMARY KEY,
    organization_name VARCHAR(150) NOT NULL,
    contract_identifier VARCHAR(75),
    CONSTRAINT fk_external_party_supertype
        FOREIGN KEY (party_id)
        REFERENCES responsible_party (party_id)
        ON DELETE CASCADE,
    CONSTRAINT uq_external_party_contract
        UNIQUE (organization_name, contract_identifier)
);

CREATE TABLE IF NOT EXISTS incident_status_history (
    status_history_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    incident_id BIGINT NOT NULL,
    old_status VARCHAR(30),
    new_status VARCHAR(30) NOT NULL,
    changed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    changed_by VARCHAR(150) NOT NULL DEFAULT CURRENT_USER,
    CONSTRAINT fk_status_history_incident
        FOREIGN KEY (incident_id)
        REFERENCES performance_incident (incident_id)
        ON DELETE CASCADE,
    CONSTRAINT chk_status_history_old_status
        CHECK (old_status IS NULL OR old_status IN ('Reported', 'Investigating', 'Mitigated', 'Resolved', 'Closed')),
    CONSTRAINT chk_status_history_new_status
        CHECK (new_status IN ('Reported', 'Investigating', 'Mitigated', 'Resolved', 'Closed'))
);
