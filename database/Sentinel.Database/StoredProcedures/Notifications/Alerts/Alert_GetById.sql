CREATE PROCEDURE [notifications].[Alert_GetById]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        AL.[Id],
        AL.[MonitoringEventId],
        AL.[ActionOperationId],
        AL.[MediaTypeId],
        AL.[UserId],
        AL.[Destination],
        AL.[Subject],
        AL.[Message],
        AL.[Status],
        AL.[AttemptCount],
        AL.[MaxAttempts],
        AL.[RetryIntervalSeconds],
        AL.[CreatedAtUtc],
        AL.[ScheduledAtUtc],
        AL.[NextAttemptAtUtc],
        AL.[LastAttemptAtUtc],
        AL.[SentAtUtc],
        AL.[CompletedAtUtc],
        AL.[LockedUntilUtc],
        AL.[ProviderMessageId],
        AL.[LastError],

        E.[TriggerId],
        E.[Type] AS [EventType],
        E.[OccurredAtUtc] AS [EventOccurredAtUtc],

        A.[Id] AS [ActionId],
        A.[Name] AS [ActionName],

        MT.[Name] AS [MediaTypeName],
        MT.[ChannelType],

        U.[Username],
        U.[DisplayName] AS [UserDisplayName]

    FROM [notifications].[Alerts] AS AL

    INNER JOIN [events].[MonitoringEvents] AS E
        ON E.[Id] = AL.[MonitoringEventId]

    INNER JOIN [notifications].[ActionOperations] AS AO
        ON AO.[Id] = AL.[ActionOperationId]

    INNER JOIN [notifications].[Actions] AS A
        ON A.[Id] = AO.[ActionId]

    INNER JOIN [notifications].[MediaTypes] AS MT
        ON MT.[Id] = AL.[MediaTypeId]

    LEFT JOIN [security].[Users] AS U
        ON U.[Id] = AL.[UserId]

    WHERE AL.[Id] = @Id;
END;
GO