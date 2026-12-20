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

    DECLARE @Applied BIT;
    DECLARE @StateChanged BIT;
    DECLARE @PreviousStatus INT;
    DECLARE @CurrentStatus INT;

    DECLARE @Created BIT = 0;
    DECLARE @OwnTransaction BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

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

        EXEC [telemetry].[TriggerState_Upsert]
            @TriggerId = @TriggerId,
            @Status = 2,
            @EvaluationAtUtc = @OccurredAtUtc,
            @Applied = @Applied OUTPUT,
            @StateChanged = @StateChanged OUTPUT,
            @PreviousStatus = @PreviousStatus OUTPUT,
            @CurrentStatus = @CurrentStatus OUTPUT;

        SELECT
            @ProblemId = [Id],
            @OpeningEventId = [OpeningEventId]
        FROM [events].[Problems]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [TriggerId] = @TriggerId
            AND [ResolvedAtUtc] IS NULL;

        -- Create a problem only when the evaluation
        -- was accepted and no active problem exists.
        IF @Applied = 1
            AND @ProblemId IS NULL
        BEGIN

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

            SET @Created = 1;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @ProblemId AS [ProblemId],
            @OpeningEventId AS [OpeningEventId],
            @Created AS [Created],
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