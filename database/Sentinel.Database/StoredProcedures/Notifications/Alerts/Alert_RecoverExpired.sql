CREATE PROCEDURE [notifications].[Alert_RecoverExpired]
    @BatchSize INT = 1000
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @BatchSize IS NULL
        OR @BatchSize NOT BETWEEN 1 AND 10000
        THROW 58063, 'Invalid alert batch size.', 1;

    DECLARE @NowUtc DATETIME2(7) = SYSUTCDATETIME();

    DECLARE @Recovered TABLE
    (
        [Id] BIGINT,
        [Status] INT
    );

    ;WITH [ExpiredAlerts] AS
    (
        SELECT TOP (@BatchSize)
            AL.*

        FROM [notifications].[Alerts] AS AL
            WITH (UPDLOCK, READPAST, READCOMMITTEDLOCK)

        WHERE
            AL.[Status] = 1
            AND AL.[LockedUntilUtc] <= @NowUtc

        ORDER BY
            AL.[LockedUntilUtc],
            AL.[Id]
    )

    UPDATE [ExpiredAlerts]

    SET
        [Status] =
            CASE
                WHEN [AttemptCount] < [MaxAttempts]
                    THEN 4
                ELSE 3
            END,

        [NextAttemptAtUtc] =
            CASE
                WHEN [AttemptCount] < [MaxAttempts]
                    THEN DATEADD
                    (
                        SECOND,
                        [RetryIntervalSeconds],
                        @NowUtc
                    )
                ELSE NULL
            END,

        [CompletedAtUtc] =
            CASE
                WHEN [AttemptCount] < [MaxAttempts]
                    THEN NULL
                ELSE @NowUtc
            END,

        [LastError] =
            N'Notification processing lock expired.',

        [LockToken] = NULL,
        [LockedUntilUtc] = NULL

    OUTPUT
        INSERTED.[Id],
        INSERTED.[Status]

    INTO @Recovered;

    SELECT
        COUNT_BIG(*) AS [RecoveredCount],

        COUNT_BIG
        (
            CASE WHEN [Status] = 4 THEN 1 END
        ) AS [RetryScheduledCount],

        COUNT_BIG
        (
            CASE WHEN [Status] = 3 THEN 1 END
        ) AS [FailedCount]

    FROM @Recovered;
END;
GO