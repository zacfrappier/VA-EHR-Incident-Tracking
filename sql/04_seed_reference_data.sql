SET search_path TO va_ehr_tracking, public;

INSERT INTO incident_type (type_name, type_description)
VALUES
    ('Outage', 'The EHR or a required service is unavailable.'),
    ('Performance Degradation', 'The EHR is available but operates below expected performance.'),
    ('Incomplete Functionality', 'A system function is available but does not operate as intended.'),
    ('Data Synchronization Failure', 'Data fails to transfer or remain synchronized between systems.'),
    ('Interface Failure', 'An interface or exchange connection fails to process data correctly.')
ON CONFLICT (type_name) DO NOTHING;

INSERT INTO ehr_system (system_name, system_type, vendor, version, system_status)
VALUES
    ('Federal EHR', 'Electronic Health Record', 'Oracle Health', 'Prototype', 'Active'),
    ('VistA', 'Legacy Electronic Health Record', 'Department of Veterans Affairs', 'Legacy', 'Legacy'),
    ('Joint Longitudinal Viewer', 'Clinical Data Viewer', 'Department of Veterans Affairs / Department of Defense', 'Prototype', 'Active')
ON CONFLICT (system_name) DO NOTHING;

INSERT INTO responsible_party (party_name, party_type, contact_information)
VALUES
    ('Department of Veterans Affairs', 'Government Agency', NULL),
    ('Oracle Health', 'EHR Vendor', NULL),
    ('Department of Defense', 'Government Agency', NULL),
    ('Local Facility IT', 'Facility Support Team', NULL)
ON CONFLICT (party_name) DO NOTHING;
