# Relational Schema

The project uses the following normalized relations.

```text
Facility(
    FacilityID PK,
    FacilityName,
    FacilityType,
    Location,
    VISN
)

EHRSystem(
    EHRSystemID PK,
    SystemName,
    SystemType,
    Vendor,
    Version,
    SystemStatus
)

SystemComponent(
    ComponentID PK,
    EHRSystemID FK,
    ComponentName,
    ComponentType,
    Description
)

PerformanceIncident(
    IncidentID PK,
    EHRSystemID FK,
    IncidentTitle,
    IncidentDescription,
    ReportedAt,
    StartTime,
    EndTime,
    ResolvedAt,
    Priority,
    IncidentStatus,
    PatientCareImpact
)

IncidentType(
    IncidentTypeID PK,
    TypeName,
    TypeDescription
)

IncidentTypeAssignment(
    IncidentID PK/FK,
    IncidentTypeID PK/FK
)

IncidentFacility(
    IncidentID PK/FK,
    FacilityID PK/FK,
    FacilityImpactDescription
)

ResponsibleParty(
    PartyID PK,
    PartyName,
    PartyType,
    ContactInformation
)

IncidentResponsibility(
    IncidentID PK/FK,
    PartyID PK/FK,
    ResponsibilityRole,
    StartTime PK,
    EndTime,
    IsCurrent
)

TroubleTicket(
    TicketID PK,
    IncidentID FK,
    TicketNumber,
    OpenedAt,
    ClosedAt,
    TicketStatus,
    ResolutionDescription
)

ConfigurationChange(
    ChangeRequestID PK,
    RequestedByPartyID FK,
    ChangeTitle,
    ChangeDescription,
    RequestedAt,
    ChangePriority,
    ChangeStatus,
    ApprovedAt,
    ImplementedAt,
    PatientSafetyImpact
)

IncidentChangeLink(
    IncidentID PK/FK,
    ChangeRequestID PK/FK,
    RelationshipType,
    EvidenceDescription
)

RootCauseAnalysis(
    AnalysisID PK,
    IncidentID FK,
    AnalystPartyID FK,
    AnalysisDate,
    RootCauseSummary,
    ContributingFactors,
    ConfidenceLevel
)

RemediationAction(
    ActionID PK,
    IncidentID FK,
    AssignedPartyID FK,
    ActionType,
    ActionDescription,
    DueDate,
    CompletionDate,
    ActionStatus
)

PatientSafetyEvent(
    SafetyEventID PK,
    AnonymousCaseReference,
    EventDate,
    EventCategory,
    Severity,
    Description,
    Outcome,
    ReportedAt,
    SafetyEventStatus
)

IncidentSafetyLink(
    IncidentID PK/FK,
    SafetyEventID PK/FK,
    RelationshipType,
    EvidenceDescription,
    ConfidenceLevel,
    ReviewedByPartyID FK,
    ReviewedAt
)
```
