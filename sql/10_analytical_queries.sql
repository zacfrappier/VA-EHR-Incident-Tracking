SET search_path TO va_ehr_tracking, public;

-- CTE + window-function analysis: 
-- rank facilities by unresolved incident load.

WITH facility_incidents AS (
    SELECT
        f.facility_id,
        f.facility_name,
        COUNT(*) AS unresolved_incident_count,
        COUNT(*) FILTER (WHERE i.priority IN ('Critical', 'High')) AS urgent_incident_count,
        AVG(EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - i.reported_at)) / 86400.0)
            AS average_age_days
    FROM facility AS f
    JOIN incident_facility AS inf
        ON inf.facility_id = f.facility_id
    JOIN performance_incident AS i
        ON i.incident_id = inf.incident_id
    WHERE i.incident_status NOT IN ('Resolved', 'Closed')
    GROUP BY f.facility_id, f.facility_name
),
ranked_facilities AS (
    SELECT
        facility_id,
        facility_name,
        unresolved_incident_count,
        urgent_incident_count,
        ROUND(average_age_days::NUMERIC, 2) AS average_age_days,
        RANK() OVER (ORDER BY unresolved_incident_count DESC) AS incident_load_rank,
        DENSE_RANK() OVER (ORDER BY urgent_incident_count DESC) AS urgent_load_rank,
        SUM(unresolved_incident_count) OVER () AS total_unresolved_incidents
    FROM facility_incidents
)
SELECT *
FROM ranked_facilities
ORDER BY incident_load_rank, facility_name;
