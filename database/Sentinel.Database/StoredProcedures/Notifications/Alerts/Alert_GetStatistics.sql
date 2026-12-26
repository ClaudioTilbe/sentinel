CREATE PROCEDURE [notifications].[Alert_GetStatistics]
    @MediaTypeId BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @NowUtc DATETIME2(7) = SYSUTCDATETIME();

    SELECT
        COUNT_BIG(*) AS [TotalCount],

        COUNT_BIG
        (
            CASE WHEN [Status] = 0 THEN 1 END
        ) AS [PendingCount],

        COUNT_BIG
        (
            CASE WHEN [Status] = 1 THEN 1 END
        ) AS [ProcessingCount],

        COUNT_BIG
        (
            CASE WHEN [Status] = 2 THEN 1 END
        ) AS [SentCount],

        COUNT_BIG
        (
            CASE WHEN [Status] = 3 THEN 1 END
        ) AS [FailedCount],

        COUNT_BIG
        (
            CASE WHEN [Status] = 4 THEN 1 END
        ) AS [RetryScheduledCount],

        COUNT_BIG
        (
            CASE WHEN [Status] = 5 THEN 1 END
        ) AS [CancelledCount],

        COUNT_BIG
        (
            CASE
                WHEN
                (
                    [Status] = 0
                    AND [ScheduledAtUtc] <= @NowUtc
                )
                OR
                (
                    [Status] = 4
                    AND [NextAttemptAtUtc] <= @NowUtc
                )
                THEN 1
            END
        ) AS [ReadyCount],

        COUNT_BIG
        (
            CASE
                WHEN [Status] = 1
                    AND [LockedUntilUtc] <= @NowUtc
                    THEN 1
            END
        ) AS [ExpiredLockCount],

        MIN
        (
            CASE
                WHEN [Status] = 0
                    AND [ScheduledAtUtc] <= @NowUtc
                    THEN [ScheduledAtUtc]

                WHEN [Status] = 4
                    AND [NextAttemptAtUtc] <= @NowUtc
                    THEN [NextAttemptAtUtc]
            END
        ) AS [OldestReadyAtUtc],

        COALESCE
        (
            SUM(CONVERT(BIGINT, [AttemptCount])),
            CONVERT(BIGINT, 0)
        ) AS [TotalAttempts]

    FROM [notifications].[Alerts]

    WHERE
        @MediaTypeId IS NULL
        OR [MediaTypeId] = @MediaTypeId;
END;
GO