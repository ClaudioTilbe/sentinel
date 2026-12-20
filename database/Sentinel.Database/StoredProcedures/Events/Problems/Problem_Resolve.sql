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

    DECLARE @Applied BIT;
    DECLARE @StateChanged BIT;
    DECLARE @PreviousStatus INT;
    DECLARE @CurrentStatus INT;

    DECLARE @Resolved BIT = 0;
    DECLARE @OwnTransaction BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        -- Serialize problem operations for the same trigger.
        SELECT
            @ExistingTriggerId = [Id]
        FROM [monitoring].[Triggers]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @TriggerId;

        IF @ExistingTriggerId IS NULL
            THROW 51057, 'Trigger does not exist.', 1;

        EXEC [telemetry].[TriggerState_Upsert]
            @TriggerId = @TriggerId,
            @Status = 1,
            @EvaluationAtUtc = @OccurredAtUtc,
            @Applied = @Applied OUTPUT,
            @StateChanged = @StateChanged OUTPUT,
            @PreviousStatus = @PreviousStatus OUTPUT,
            @CurrentStatus = @CurrentStatus OUTPUT;

        SELECT
            @ProblemId = [Id],
            @StartedAtUtc = [StartedAtUtc]
        FROM [events].[Problems]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [TriggerId] = @TriggerId
            AND [ResolvedAtUtc] IS NULL;

        -- Resolve a problem only when the evaluation
        -- was accepted and an active problem exists.
        IF @Applied = 1
            AND @ProblemId IS NOT NULL
        BEGIN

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

            SET @Resolved = 1;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @ProblemId AS [ProblemId],
            @RecoveryEventId AS [RecoveryEventId],
            @Resolved AS [Resolved],
            @Applied AS [Applied];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1
            AND XACT_STATE() <> 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        THROW;

    END CATCH;
END;
GO