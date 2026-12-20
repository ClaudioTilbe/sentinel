CREATE PROCEDURE [events].[Problem_GetHistory]
    @FromUtc DATETIME2(7),
    @ToUtc DATETIME2(7),
    @MinimumSeverity INT = NULL,
    @HostId BIGINT = NULL,
    @TriggerId BIGINT = NULL,
    @IsResolved BIT = NULL,
    @IsAcknowledged BIT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 100
AS
BEGIN
    SET NOCOUNT ON;

    IF @FromUtc IS NULL OR @ToUtc IS NULL
        THROW 53001, 'Event date range is required.', 1;

    IF @FromUtc >= @ToUtc
        THROW 53002, 'Invalid event date range.', 1;

    IF @MinimumSeverity IS NOT NULL
        AND @MinimumSeverity NOT BETWEEN 1 AND 5
        THROW 53011, 'Invalid problem severity.', 1;

    IF @PageNumber IS NULL OR @PageNumber < 1
        THROW 53004, 'Invalid page number.', 1;

    IF @PageSize IS NULL
        OR @PageSize NOT BETWEEN 1 AND 1000
        THROW 53005, 'Page size must be between 1 and 1000.', 1;

    DECLARE @Offset BIGINT =
        (CAST(@PageNumber AS BIGINT) - 1) * @PageSize;

    DECLARE @CurrentUtc DATETIME2(7) =
        SYSUTCDATETIME();

    SELECT
        P.[Id],
        P.[TriggerId],
        T.[Name] AS [TriggerName],
        P.[OpeningEventId],
        OE.[Message] AS [OpeningMessage],
        P.[RecoveryEventId],
        RE.[Message] AS [RecoveryMessage],
        P.[StartedAtUtc],
        P.[ResolvedAtUtc],
        P.[Severity],
        P.[IsAcknowledged],

        CAST
        (
            CASE
                WHEN P.[ResolvedAtUtc] IS NOT NULL THEN 1
                ELSE 0
            END
            AS BIT
        ) AS [IsResolved],

        DATEDIFF_BIG
        (
            SECOND,
            P.[StartedAtUtc],
            COALESCE(P.[ResolvedAtUtc], @CurrentUtc)
        ) AS [DurationSeconds]

    FROM [events].[Problems] AS P

    INNER JOIN [monitoring].[Triggers] AS T
        ON T.[Id] = P.[TriggerId]

    INNER JOIN [events].[MonitoringEvents] AS OE
        ON OE.[TriggerId] = P.[TriggerId]
        AND OE.[Id] = P.[OpeningEventId]

    LEFT JOIN [events].[MonitoringEvents] AS RE
        ON RE.[TriggerId] = P.[TriggerId]
        AND RE.[Id] = P.[RecoveryEventId]

    WHERE P.[StartedAtUtc] < @ToUtc
        AND
        (
            P.[ResolvedAtUtc] IS NULL
            OR P.[ResolvedAtUtc] > @FromUtc
        )
        AND
        (
            @MinimumSeverity IS NULL
            OR P.[Severity] >= @MinimumSeverity
        )
        AND
        (
            @TriggerId IS NULL
            OR P.[TriggerId] = @TriggerId
        )
        AND
        (
            @IsAcknowledged IS NULL
            OR P.[IsAcknowledged] = @IsAcknowledged
        )
        AND
        (
            @IsResolved IS NULL
            OR
            (
                @IsResolved = 1
                AND P.[ResolvedAtUtc] IS NOT NULL
            )
            OR
            (
                @IsResolved = 0
                AND P.[ResolvedAtUtc] IS NULL
            )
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
                WHERE TI.[TriggerId] = P.[TriggerId]
                    AND I.[HostId] = @HostId
            )
        )

    ORDER BY
        P.[StartedAtUtc] DESC,
        P.[Id] DESC

    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    SELECT
        COUNT_BIG(*) AS [TotalCount]

    FROM [events].[Problems] AS P

    INNER JOIN [monitoring].[Triggers] AS T
        ON T.[Id] = P.[TriggerId]

    WHERE P.[StartedAtUtc] < @ToUtc
        AND
        (
            P.[ResolvedAtUtc] IS NULL
            OR P.[ResolvedAtUtc] > @FromUtc
        )
        AND
        (
            @MinimumSeverity IS NULL
            OR P.[Severity] >= @MinimumSeverity
        )
        AND
        (
            @TriggerId IS NULL
            OR P.[TriggerId] = @TriggerId
        )
        AND
        (
            @IsAcknowledged IS NULL
            OR P.[IsAcknowledged] = @IsAcknowledged
        )
        AND
        (
            @IsResolved IS NULL
            OR
            (
                @IsResolved = 1
                AND P.[ResolvedAtUtc] IS NOT NULL
            )
            OR
            (
                @IsResolved = 0
                AND P.[ResolvedAtUtc] IS NULL
            )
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
                WHERE TI.[TriggerId] = P.[TriggerId]
                    AND I.[HostId] = @HostId
            )
        );
END;
GO