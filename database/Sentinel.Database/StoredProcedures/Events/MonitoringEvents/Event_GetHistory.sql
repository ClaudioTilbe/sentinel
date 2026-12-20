CREATE PROCEDURE [events].[Event_GetHistory]
    @FromUtc DATETIME2(7),
    @ToUtc DATETIME2(7),
    @EventType INT = NULL,
    @TriggerId BIGINT = NULL,
    @HostId BIGINT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 100
AS
BEGIN
    SET NOCOUNT ON;

    IF @FromUtc IS NULL OR @ToUtc IS NULL
        THROW 53001, 'Event date range is required.', 1;

    IF @FromUtc >= @ToUtc
        THROW 53002, 'Invalid event date range.', 1;

    IF @EventType IS NOT NULL
        AND @EventType NOT IN (1, 2)
        THROW 53003, 'Invalid event type.', 1;

    IF @PageNumber IS NULL OR @PageNumber < 1
        THROW 53004, 'Invalid page number.', 1;

    IF @PageSize IS NULL
        OR @PageSize NOT BETWEEN 1 AND 1000
        THROW 53005, 'Page size must be between 1 and 1000.', 1;

    DECLARE @Offset BIGINT =
        (CAST(@PageNumber AS BIGINT) - 1) * @PageSize;

    SELECT
        ME.[Id],
        ME.[TriggerId],
        T.[Name] AS [TriggerName],
        ME.[Type],
        ME.[OccurredAtUtc],
        ME.[Message]
    FROM [events].[MonitoringEvents] AS ME
    INNER JOIN [monitoring].[Triggers] AS T
        ON T.[Id] = ME.[TriggerId]
    WHERE ME.[OccurredAtUtc] >= @FromUtc
        AND ME.[OccurredAtUtc] < @ToUtc
        AND
        (
            @EventType IS NULL
            OR ME.[Type] = @EventType
        )
        AND
        (
            @TriggerId IS NULL
            OR ME.[TriggerId] = @TriggerId
        )
        AND
        (
            @HostId IS NULL
            OR T.[HostId] = @HostId
            OR EXISTS
            (
                SELECT 1
                FROM [monitoring].[TriggerItems] AS TI
                INNER JOIN [monitoring].[Items] AS I
                    ON I.[Id] = TI.[ItemId]
                WHERE TI.[TriggerId] = ME.[TriggerId]
                    AND I.[HostId] = @HostId
            )
        )
    ORDER BY
        ME.[OccurredAtUtc] DESC,
        ME.[Id] DESC
    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    SELECT
        COUNT_BIG(*) AS [TotalCount]
    FROM [events].[MonitoringEvents] AS ME
    INNER JOIN [monitoring].[Triggers] AS T
        ON T.[Id] = ME.[TriggerId]
    WHERE ME.[OccurredAtUtc] >= @FromUtc
        AND ME.[OccurredAtUtc] < @ToUtc
        AND
        (
            @EventType IS NULL
            OR ME.[Type] = @EventType
        )
        AND
        (
            @TriggerId IS NULL
            OR ME.[TriggerId] = @TriggerId
        )
        AND
        (
            @HostId IS NULL
            OR T.[HostId] = @HostId
            OR EXISTS
            (
                SELECT 1
                FROM [monitoring].[TriggerItems] AS TI
                INNER JOIN [monitoring].[Items] AS I
                    ON I.[Id] = TI.[ItemId]
                WHERE TI.[TriggerId] = ME.[TriggerId]
                    AND I.[HostId] = @HostId
            )
        );
END;
GO