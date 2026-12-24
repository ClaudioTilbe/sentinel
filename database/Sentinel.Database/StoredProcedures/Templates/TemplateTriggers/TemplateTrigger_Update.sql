CREATE PROCEDURE [templates].[TemplateTrigger_Update]
    @TemplateId BIGINT,
    @Id BIGINT,
    @Name NVARCHAR(256),
    @Severity INT,
    @Operator INT,
    @Aggregation INT,
    @Threshold FLOAT(53),
    @RecoveryThreshold FLOAT(53) = NULL,
    @EvaluationWindowSeconds INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');

    IF @Name IS NULL
        THROW 55023, 'Template trigger name is required.', 1;

    IF @Severity IS NULL
        OR @Severity NOT IN (1, 2, 3, 4, 5)
        THROW 55024, 'Invalid trigger severity.', 1;

    IF @Operator IS NULL
        OR @Operator NOT IN (1, 2, 3, 4, 5, 6)
        THROW 55025, 'Invalid trigger operator.', 1;

    IF @Aggregation IS NULL
        OR @Aggregation NOT IN (1, 2, 3, 4)
        THROW 55026, 'Invalid trigger aggregation.', 1;

    IF @Threshold IS NULL
        THROW 55027, 'Trigger threshold is required.', 1;

    IF @EvaluationWindowSeconds IS NOT NULL
        AND @EvaluationWindowSeconds <= 0
        THROW 55028, 'Invalid evaluation window.', 1;

    IF
    (
        @Aggregation = 1
        AND @EvaluationWindowSeconds IS NOT NULL
    )
    OR
    (
        @Aggregation IN (2, 3, 4)
        AND @EvaluationWindowSeconds IS NULL
    )
        THROW 55029, 'Invalid aggregation and evaluation window combination.', 1;

    IF @RecoveryThreshold IS NOT NULL
    BEGIN

        IF @Operator IN (3, 4)
            THROW 55030, 'Recovery threshold is not supported for this operator.', 1;

        IF @Operator IN (1, 5)
            AND @RecoveryThreshold >= @Threshold
            THROW 55031, 'Recovery threshold must be lower than threshold.', 1;

        IF @Operator IN (2, 6)
            AND @RecoveryThreshold <= @Threshold
            THROW 55032, 'Recovery threshold must be greater than threshold.', 1;

    END;

    DECLARE @CurrentVersion INT;
    DECLARE @NewVersion INT;
    DECLARE @Changed BIT = 0;
    DECLARE @OwnTransaction BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT
            @CurrentVersion = [Version]
        FROM [templates].[Templates]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @TemplateId;

        IF @CurrentVersion IS NULL
            THROW 55007, 'Template does not exist.', 1;

        IF NOT EXISTS
        (
            SELECT 1
            FROM [templates].[TemplateTriggers]
                WITH (UPDLOCK, HOLDLOCK)
            WHERE
                [Id] = @Id
                AND [TemplateId] = @TemplateId
        )
            THROW 55033, 'Template trigger does not exist.', 1;

        SET @NewVersion = @CurrentVersion;

        UPDATE TT
        SET
            [Name] = @Name,
            [Severity] = @Severity,
            [Operator] = @Operator,
            [Aggregation] = @Aggregation,
            [Threshold] = @Threshold,
            [RecoveryThreshold] = @RecoveryThreshold,
            [EvaluationWindowSeconds] = @EvaluationWindowSeconds
        FROM [templates].[TemplateTriggers] AS TT
        WHERE
            TT.[Id] = @Id
            AND TT.[TemplateId] = @TemplateId
            AND EXISTS
            (
                SELECT
                    CONVERT(VARBINARY(MAX), TT.[Name]),
                    TT.[Severity],
                    TT.[Operator],
                    TT.[Aggregation],
                    TT.[Threshold],
                    TT.[RecoveryThreshold],
                    TT.[EvaluationWindowSeconds]

                EXCEPT

                SELECT
                    CONVERT(VARBINARY(MAX), @Name),
                    @Severity,
                    @Operator,
                    @Aggregation,
                    @Threshold,
                    @RecoveryThreshold,
                    @EvaluationWindowSeconds
            );

        IF @@ROWCOUNT > 0
        BEGIN

            SET @Changed = 1;

            EXEC [templates].[Template_IncrementVersion]
                @Id = @TemplateId,
                @NewVersion = @NewVersion OUTPUT;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            @Changed AS [Changed],
            @NewVersion AS [TemplateVersion];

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