CREATE PROCEDURE [events].[Problem_Open]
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

    DECLARE @Severity INT;
    DECLARE @IsEnabled BIT;
    DECLARE @ProblemId BIGINT;
    DECLARE @OpeningEventId BIGINT;

    DECLARE @StateResult TABLE
    (
        [Applied] BIT NOT NULL,
        [StateChanged] BIT NOT NULL,
        [PreviousStatus] INT NOT NULL,
        [CurrentStatus] INT NOT NULL
    );

    BEGIN TRY
        BEGIN TRANSACTION;

        -- Serialize problem operations for the same trigger.
        SELECT
            @Severity = [Severity],
            @IsEnabled = [IsEnabled]
        FROM [monitoring].[Triggers]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @TriggerId;

        IF @Severity IS NULL
            THROW 51057, 'Trigger does not exist.', 1;

        IF @IsEnabled = 0
            THROW 53009, 'Cannot open a problem for a disabled trigger.', 1;

        INSERT INTO @StateResult
        (
            [Applied],
            [StateChanged],
            [PreviousStatus],
            [CurrentStatus]
        )
        EXEC [telemetry].[TriggerState_Upsert]
            @TriggerId = @TriggerId,
            @Status = 2,
            @EvaluationAtUtc = @OccurredAtUtc;

        SELECT
            @ProblemId = [Id],
            @OpeningEventId = [OpeningEventId]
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
                @OpeningEventId AS [OpeningEventId],
                CAST(0 AS BIT) AS [Created],
                CAST(0 AS BIT) AS [Applied];

            RETURN;
        END;

        -- Do not create another problem if one is already active.
        IF @ProblemId IS NOT NULL
        BEGIN
            COMMIT TRANSACTION;

            SELECT
                @ProblemId AS [ProblemId],
                @OpeningEventId AS [OpeningEventId],
                CAST(0 AS BIT) AS [Created],
                CAST(1 AS BIT) AS [Applied];

            RETURN;
        END;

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
            1,
            @OccurredAtUtc,
            @Message
        );

        SET @OpeningEventId =
            CAST(SCOPE_IDENTITY() AS BIGINT);

        INSERT INTO [events].[Problems]
        (
            [TriggerId],
            [OpeningEventId],
            [RecoveryEventId],
            [StartedAtUtc],
            [ResolvedAtUtc],
            [Severity],
            [IsAcknowledged]
        )
        VALUES
        (
            @TriggerId,
            @OpeningEventId,
            NULL,
            @OccurredAtUtc,
            NULL,
            @Severity,
            0
        );

        SET @ProblemId =
            CAST(SCOPE_IDENTITY() AS BIGINT);

        COMMIT TRANSACTION;

        SELECT
            @ProblemId AS [ProblemId],
            @OpeningEventId AS [OpeningEventId],
            CAST(1 AS BIT) AS [Created],
            CAST(1 AS BIT) AS [Applied];

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO