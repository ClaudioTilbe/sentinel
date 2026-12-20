CREATE PROCEDURE [events].[Problem_Resolve]
    @TriggerId BIGINT,
    @OccurredAtUtc DATETIME2(7),
    @Message NVARCHAR(2048)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Message = NULLIF(TRIM(@Message), N'');

    IF @TriggerId IS NULL
        THROW 52025, 'Trigger identifier is required.', 1;

    IF @OccurredAtUtc IS NULL
        THROW 53007, 'Event timestamp is required.', 1;

    IF @Message IS NULL
        THROW 53008, 'Event message is required.', 1;

    DECLARE @ExistingTriggerId BIGINT;
    DECLARE @ProblemId BIGINT;
    DECLARE @RecoveryEventId BIGINT;
    DECLARE @StartedAtUtc DATETIME2(7);

    DECLARE @StateResult TABLE
    (
        [Applied] BIT NOT NULL,
        [StateChanged] BIT NOT NULL,
        [PreviousStatus] INT NOT NULL,
        [CurrentStatus] INT NOT NULL
    );

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT
            @ExistingTriggerId = [Id]
        FROM [monitoring].[Triggers]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @TriggerId;

        IF @ExistingTriggerId IS NULL
            THROW 51057, 'Trigger does not exist.', 1;

        INSERT INTO @StateResult
        (
            [Applied],
            [StateChanged],
            [PreviousStatus],
            [CurrentStatus]
        )
        EXEC [telemetry].[TriggerState_Upsert]
            @TriggerId = @TriggerId,
            @Status = 1,
            @EvaluationAtUtc = @OccurredAtUtc;

        SELECT
            @ProblemId = [Id],
            @StartedAtUtc = [StartedAtUtc]
        FROM [events].[Problems]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [TriggerId] = @TriggerId
            AND [ResolvedAtUtc] IS NULL;

        -- Ignore duplicated or outdated evaluations.
        IF EXISTS
        (
            SELECT 1
            FROM @StateResult
            WHERE [Applied] = 0
        )
        BEGIN
            COMMIT TRANSACTION;

            SELECT
                @ProblemId AS [ProblemId],
                CAST(NULL AS BIGINT) AS [RecoveryEventId],
                CAST(0 AS BIT) AS [Resolved],
                CAST(0 AS BIT) AS [Applied];

            RETURN;
        END;

        -- A healthy trigger does not necessarily have
        -- an active problem to resolve.
        IF @ProblemId IS NULL
        BEGIN
            COMMIT TRANSACTION;

            SELECT
                CAST(NULL AS BIGINT) AS [ProblemId],
                CAST(NULL AS BIGINT) AS [RecoveryEventId],
                CAST(0 AS BIT) AS [Resolved],
                CAST(1 AS BIT) AS [Applied];

            RETURN;
        END;

        IF @OccurredAtUtc < @StartedAtUtc
            THROW 53010, 'Recovery timestamp cannot precede problem start.', 1;

        INSERT INTO [events].[MonitoringEvents]
        (
            [TriggerId],
            [Type],
            [OccurredAtUtc],
            [Message]
        )
        VALUES
        (
            @TriggerId,
            2,
            @OccurredAtUtc,
            @Message
        );

        SET @RecoveryEventId =
            CAST(SCOPE_IDENTITY() AS BIGINT);

        UPDATE [events].[Problems]
        SET
            [RecoveryEventId] = @RecoveryEventId,
            [ResolvedAtUtc] = @OccurredAtUtc
        WHERE [Id] = @ProblemId;

        COMMIT TRANSACTION;

        SELECT
            @ProblemId AS [ProblemId],
            @RecoveryEventId AS [RecoveryEventId],
            CAST(1 AS BIT) AS [Resolved],
            CAST(1 AS BIT) AS [Applied];

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO