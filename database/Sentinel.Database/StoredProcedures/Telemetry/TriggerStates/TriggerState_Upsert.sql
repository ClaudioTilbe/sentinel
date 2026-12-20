CREATE PROCEDURE [telemetry].[TriggerState_Upsert]
    @TriggerId BIGINT,
    @Status INT,
    @EvaluationAtUtc DATETIME2(7),
    @Applied BIT OUTPUT,
    @StateChanged BIT OUTPUT,
    @PreviousStatus INT OUTPUT,
    @CurrentStatus INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Applied = 0;
    SET @StateChanged = 0;
    SET @PreviousStatus = 0;
    SET @CurrentStatus = 0;

    IF @TriggerId IS NULL
        THROW 52025, 'Trigger identifier is required.', 1;

    IF @Status IS NULL OR @Status NOT IN (0, 1, 2)
        THROW 52026, 'Invalid trigger status.', 1;

    IF @EvaluationAtUtc IS NULL
        THROW 52027, 'Evaluation timestamp is required.', 1;

    DECLARE @ExistingTriggerId BIGINT;
    DECLARE @LastEvaluationAtUtc DATETIME2(7);
    DECLARE @OwnTransaction BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        IF NOT EXISTS
        (
            SELECT 1
            FROM [monitoring].[Triggers]
                WITH (UPDLOCK, HOLDLOCK)
            WHERE [Id] = @TriggerId
        )
            THROW 51057, 'Trigger does not exist.', 1;

        SELECT
            @ExistingTriggerId = [TriggerId],
            @PreviousStatus = [Status],
            @LastEvaluationAtUtc = [LastEvaluationAtUtc]
        FROM [telemetry].[TriggerStates]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [TriggerId] = @TriggerId;

        SET @CurrentStatus = @PreviousStatus;

        -- Ignore duplicated or outdated evaluations.
        IF @LastEvaluationAtUtc IS NOT NULL
            AND @EvaluationAtUtc <= @LastEvaluationAtUtc
        BEGIN

            IF @OwnTransaction = 1
                COMMIT TRANSACTION;

            RETURN;
        END;

        SET @StateChanged =
            CASE
                WHEN @PreviousStatus <> @Status THEN 1
                ELSE 0
            END;

        IF @ExistingTriggerId IS NULL
        BEGIN
            INSERT INTO [telemetry].[TriggerStates]
            (
                [TriggerId],
                [Status],
                [LastEvaluationAtUtc],
                [LastChangeAtUtc]
            )
            VALUES
            (
                @TriggerId,
                @Status,
                @EvaluationAtUtc,
                CASE
                    WHEN @StateChanged = 1
                        THEN @EvaluationAtUtc
                    ELSE NULL
                END
            );
        END
        ELSE
        BEGIN
            UPDATE [telemetry].[TriggerStates]
            SET
                [Status] = @Status,
                [LastEvaluationAtUtc] = @EvaluationAtUtc,
                [LastChangeAtUtc] =
                    CASE
                        WHEN @StateChanged = 1
                            THEN @EvaluationAtUtc
                        ELSE [LastChangeAtUtc]
                    END
            WHERE [TriggerId] = @TriggerId;
        END;

        SET @Applied = 1;
        SET @CurrentStatus = @Status;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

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