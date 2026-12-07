# Enterprise Management and Disaster Recovery Plan

## Scope

This plan describes how the PostgreSQL VA EHR incident-tracking prototype could be operated in an enterprise environment. The prototype uses synthetic data and is not approved for production clinical use.

## Backup strategy

### Logical backups

Use `pg_dump` for regular logical backups of the database:

```bash
pg_dump --format=custom --file=va_ehr_tracking_YYYYMMDD.dump va_ehr_tracking
```

Recommended schedule:

- daily incremental operational exports where appropriate;
- weekly full logical backups;
- monthly retained backups for long-term recovery testing.

Backups should be encrypted at rest, transferred to a separate storage system, and retained according to organizational policy. Credentials must be supplied through a secure secret manager rather than stored in scripts.

### Physical backups and WAL archiving

For a production deployment, enable PostgreSQL continuous archiving and write-ahead-log (WAL) archiving. WAL files should be copied to geographically separate durable storage so the database can be recovered to a point immediately before a failure.

The production configuration would include settings equivalent to:

```text
archive_mode = on
archive_command = 'secure-copy-command %p /secure/wal-archive/%f'
wal_level = replica
```

The exact archive command would depend on the organization's approved storage and security infrastructure.

## Recovery objectives

The operations team should define:

- **Recovery Point Objective (RPO):** the maximum acceptable amount of data loss, such as five minutes of transactions.
- **Recovery Time Objective (RTO):** the maximum acceptable time to restore service, such as one hour for a critical incident-tracking service.

These values determine WAL-archive frequency, standby requirements, and recovery staffing.

## Disaster recovery procedure

1. Declare the database incident and preserve the failure evidence.
2. Determine whether the primary database is recoverable or whether failover is required.
3. Promote the approved standby or restore the latest base backup to a recovery environment.
4. Replay archived WAL files until the required recovery point is reached.
5. Validate row counts, primary/foreign-key integrity, status history, and recent incident records.
6. Run the application's reporting and incident-intake smoke tests.
7. Redirect approved users to the recovered database.
8. Document the event, recovery point, recovery duration, and any lost transactions.

## Security and access management

- Use separate database roles for administrators, incident intake, reporting, and read-only auditors.
- Grant only the minimum permissions required by each role.
- Store database credentials outside the repository.
- Use TLS for remote database connections.
- Record administrative and status-changing activity.
- Do not place real patient identifiers, clinical notes, or protected health information in the prototype repository.

## Monitoring and maintenance

Monitor:

- database availability;
- connection count and failed connections;
- disk capacity and WAL-archive success;
- long-running queries;
- deadlocks and lock waits;
- backup success and restore-test success;
- index and table bloat.

The indexes in `sql/03_constraints_indexes.sql` should be reviewed periodically using query statistics. Unused indexes should be evaluated because indexes improve read performance but increase write and storage costs.

## Recovery testing

Backups are not considered reliable until they have been restored successfully. Perform a recovery exercise at least quarterly in a separate environment. Record:

- backup used;
- recovery point;
- restore duration;
- row-count and integrity results;
- failures discovered;
- corrective actions.

## Prototype limitation

The current project demonstrates the management strategy but does not configure a production backup server, WAL archive, standby, or disaster-recovery environment. Those components would require infrastructure and security decisions outside the scope of this academic prototype.
