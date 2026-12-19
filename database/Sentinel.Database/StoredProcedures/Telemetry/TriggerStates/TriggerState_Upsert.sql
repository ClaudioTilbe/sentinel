CREATE PROCEDURE [telemetry].[TriggerState_Upsert]
    @TriggerId BIGINT,
    @Status INT,
    @EvaluationAtUtc DATETIME2(7)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @TriggerId IS NULL
        THROW 52025, 'Trigger identifier is required.', 1;

    IF @Status IS NULL OR @Status NOT IN (0, 1, 2)
        THROW 52026, 'Invalid trigger status.', 1;

    IF @EvaluationAtUtc IS NULL
        THROW 52027, 'Evaluation timestamp is required.', 1;

    DECLARE @ExistingTriggerId BIGINT;
    DECLARE @PreviousStatus INT = 0;
    DECLARE @LastEvaluationAtUtc DATETIME2(7);
    DECLARE @StateChanged BIT = 0;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS
        (
            SELECT 1
            FROM [monitoring].[Triggers] WITH (HOLDLOCK)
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

        -- Ignore duplicated or outdated evaluations.
        IF @LastEvaluationAtUtc IS NOT NULL
            AND @EvaluationAtUtc <= @LastEvaluationAtUtc
        BEGIN
            COMMIT TRANSACTION;

            SELECT
                CAST(0 AS BIT) AS [Applied],
                CAST(0 AS BIT) AS [StateChanged],
                @PreviousStatus AS [PreviousStatus],
                @PreviousStatus AS [CurrentStatus];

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

        COMMIT TRANSACTION;

        SELECT
            CAST(1 AS BIT) AS [Applied],
            @StateChanged AS [StateChanged],
            @PreviousStatus AS [PreviousStatus],
            @Status AS [CurrentStatus];

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO