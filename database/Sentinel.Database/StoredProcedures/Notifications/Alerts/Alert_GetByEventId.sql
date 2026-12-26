CREATE PROCEDURE [notifications].[Alert_GetByEventId]
    @MonitoringEventId BIGINT,
    @Status INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @Status IS NOT NULL
        AND @Status NOT IN (0, 1, 2, 3, 4, 5)
        THROW 58059, 'Invalid alert status.', 1;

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
        AL.[ProviderMessageId],
        AL.[LastError],

        A.[Name] AS [ActionName],
        MT.[Name] AS [MediaTypeName],
        MT.[ChannelType]

    FROM [notifications].[Alerts] AS AL

    INNER JOIN [notifications].[ActionOperations] AS AO
        ON AO.[Id] = AL.[ActionOperationId]

    INNER JOIN [notifications].[Actions] AS A
        ON A.[Id] = AO.[ActionId]

    INNER JOIN [notifications].[MediaTypes] AS MT
        ON MT.[Id] = AL.[MediaTypeId]

    WHERE
        AL.[MonitoringEventId] = @MonitoringEventId

        AND
        (
            @Status IS NULL
            OR AL.[Status] = @Status
        )

    ORDER BY
        AL.[CreatedAtUtc] DESC,
        AL.[Id] DESC;
END;
GO