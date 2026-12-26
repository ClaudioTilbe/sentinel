CREATE PROCEDURE [notifications].[Alert_GetHistory]
    @FromUtc DATETIME2(7) = NULL,
    @ToUtc DATETIME2(7) = NULL,
    @Status INT = NULL,
    @MediaTypeId BIGINT = NULL,
    @UserId BIGINT = NULL,
    @MonitoringEventId BIGINT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    IF @Status IS NOT NULL
        AND @Status NOT IN (0, 1, 2, 3, 4, 5)
        THROW 58059, 'Invalid alert status.', 1;

    IF @FromUtc IS NOT NULL
        AND @ToUtc IS NOT NULL
        AND @FromUtc >= @ToUtc
        THROW 58060, 'Invalid alert date range.', 1;

    IF @PageNumber IS NULL OR @PageNumber < 1
        THROW 58061, 'Invalid alert page number.', 1;

    IF @PageSize IS NULL OR @PageSize NOT BETWEEN 1 AND 500
        THROW 58062, 'Invalid alert page size.', 1;

    DECLARE @Offset BIGINT =
        (CONVERT(BIGINT, @PageNumber) - 1) * @PageSize;

    ------------------------------------------------------------
    -- Paginated results.
    ------------------------------------------------------------

    SELECT
        AL.[Id],
        AL.[MonitoringEventId],
        AL.[ActionOperationId],
        AL.[MediaTypeId],
        AL.[UserId],
        AL.[Destination],
        AL.[Subject],
        AL.[Status],
        AL.[AttemptCount],
        AL.[MaxAttempts],
        AL.[CreatedAtUtc],
        AL.[ScheduledAtUtc],
        AL.[NextAttemptAtUtc],
        AL.[LastAttemptAtUtc],
        AL.[SentAtUtc],
        AL.[CompletedAtUtc],
        AL.[LastError],

        MT.[Name] AS [MediaTypeName],
        MT.[ChannelType]

    FROM [notifications].[Alerts] AS AL

    INNER JOIN [notifications].[MediaTypes] AS MT
        ON MT.[Id] = AL.[MediaTypeId]

    WHERE
        (@FromUtc IS NULL OR AL.[CreatedAtUtc] >= @FromUtc)
        AND (@ToUtc IS NULL OR AL.[CreatedAtUtc] < @ToUtc)
        AND (@Status IS NULL OR AL.[Status] = @Status)
        AND (@MediaTypeId IS NULL OR AL.[MediaTypeId] = @MediaTypeId)
        AND (@UserId IS NULL OR AL.[UserId] = @UserId)
        AND
        (
            @MonitoringEventId IS NULL
            OR AL.[MonitoringEventId] = @MonitoringEventId
        )

    ORDER BY
        AL.[CreatedAtUtc] DESC,
        AL.[Id] DESC

    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    ------------------------------------------------------------
    -- Total matching records.
    ------------------------------------------------------------

    SELECT COUNT_BIG(*) AS [TotalCount]

    FROM [notifications].[Alerts] AS AL

    WHERE
        (@FromUtc IS NULL OR AL.[CreatedAtUtc] >= @FromUtc)
        AND (@ToUtc IS NULL OR AL.[CreatedAtUtc] < @ToUtc)
        AND (@Status IS NULL OR AL.[Status] = @Status)
        AND (@MediaTypeId IS NULL OR AL.[MediaTypeId] = @MediaTypeId)
        AND (@UserId IS NULL OR AL.[UserId] = @UserId)
        AND
        (
            @MonitoringEventId IS NULL
            OR AL.[MonitoringEventId] = @MonitoringEventId
        );
END;
GO