CREATE PROCEDURE [notifications].[Alert_ClaimPending]
    @BatchSize INT = 10,
    @LockDurationSeconds INT = 120
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @BatchSize IS NULL OR @BatchSize NOT BETWEEN 1 AND 1000
        THROW 58063, 'Invalid alert batch size.', 1;

    IF @LockDurationSeconds IS NULL
        OR @LockDurationSeconds NOT BETWEEN 10 AND 86400
        THROW 58064, 'Invalid alert lock duration.', 1;

    IF @@TRANCOUNT <> 0
        THROW 58065, 'Alert claim requires an independent transaction.', 1;

    DECLARE @NowUtc DATETIME2(7) = SYSUTCDATETIME();

    DECLARE @LockedUntilUtc DATETIME2(7) =
        DATEADD(SECOND, @LockDurationSeconds, @NowUtc);

    DECLARE @ClaimedAlerts TABLE
    (
        [Id] BIGINT NOT NULL PRIMARY KEY,
        [MonitoringEventId] BIGINT NOT NULL,
        [ActionOperationId] BIGINT NOT NULL,
        [MediaTypeId] BIGINT NOT NULL,
        [UserId] BIGINT NULL,
        [Destination] NVARCHAR(512) NOT NULL,
        [Subject] NVARCHAR(512) NULL,
        [Message] NVARCHAR(MAX) NOT NULL,
        [AttemptCount] INT NOT NULL,
        [MaxAttempts] INT NOT NULL,
        [RetryIntervalSeconds] INT NOT NULL,
        [LastAttemptAtUtc] DATETIME2(7) NOT NULL,
        [LockToken] UNIQUEIDENTIFIER NOT NULL,
        [LockedUntilUtc] DATETIME2(7) NOT NULL
    );

    BEGIN TRY

        BEGIN TRANSACTION;

        --------------------------------------------------------
        -- Select and acquire available alerts atomically.
        --------------------------------------------------------

        ;WITH [AvailableAlerts] AS
        (
            SELECT TOP (@BatchSize)
                AL.*

            FROM [notifications].[Alerts] AS AL
                WITH (UPDLOCK, READPAST, READCOMMITTEDLOCK)

            WHERE
                AL.[AttemptCount] < AL.[MaxAttempts]

                AND
                (
                    (
                        AL.[Status] = 0
                        AND AL.[ScheduledAtUtc] <= @NowUtc
                    )
                    OR
                    (
                        AL.[Status] = 4
                        AND AL.[NextAttemptAtUtc] <= @NowUtc
                    )
                )

            ORDER BY
                CASE
                    WHEN AL.[Status] = 4
                        THEN AL.[NextAttemptAtUtc]
                    ELSE AL.[ScheduledAtUtc]
                END,
                AL.[Id]
        )

        UPDATE [AvailableAlerts]

        SET
            [Status] = 1,
            [AttemptCount] = [AttemptCount] + 1,
            [LastAttemptAtUtc] = @NowUtc,
            [NextAttemptAtUtc] = NULL,
            [LockToken] = NEWID(),
            [LockedUntilUtc] = @LockedUntilUtc

        OUTPUT
            INSERTED.[Id],
            INSERTED.[MonitoringEventId],
            INSERTED.[ActionOperationId],
            INSERTED.[MediaTypeId],
            INSERTED.[UserId],
            INSERTED.[Destination],
            INSERTED.[Subject],
            INSERTED.[Message],
            INSERTED.[AttemptCount],
            INSERTED.[MaxAttempts],
            INSERTED.[RetryIntervalSeconds],
            INSERTED.[LastAttemptAtUtc],
            INSERTED.[LockToken],
            INSERTED.[LockedUntilUtc]

        INTO @ClaimedAlerts;

        COMMIT TRANSACTION;

        --------------------------------------------------------
        -- Return committed work to the worker.
        --------------------------------------------------------

        SELECT
            [Id],
            [MonitoringEventId],
            [ActionOperationId],
            [MediaTypeId],
            [UserId],
            [Destination],
            [Subject],
            [Message],
            [AttemptCount],
            [MaxAttempts],
            [RetryIntervalSeconds],
            [LastAttemptAtUtc],
            [LockToken],
            [LockedUntilUtc]

        FROM @ClaimedAlerts

        ORDER BY [Id];

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO