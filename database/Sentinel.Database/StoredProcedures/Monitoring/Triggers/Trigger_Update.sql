CREATE PROCEDURE [monitoring].[Trigger_Update]
    @Id BIGINT,
    @Name NVARCHAR(256),
    @Severity INT,
    @Operator INT,
    @Aggregation INT,
    @Threshold FLOAT(53),
    @RecoveryThreshold FLOAT(53),
    @EvaluationWindowSeconds INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = TRIM(@Name);

    IF @Name IS NULL OR LEN(@Name) = 0
        THROW 51047, 'Trigger name is required.', 1;

    IF @Severity IS NULL
        OR @Severity NOT IN (1, 2, 3, 4, 5)
        THROW 51048, 'Invalid trigger severity.', 1;

    IF @Operator IS NULL
        OR @Operator NOT IN (1, 2, 3, 4, 5, 6)
        THROW 51049, 'Invalid trigger operator.', 1;

    IF @Aggregation IS NULL
        OR @Aggregation NOT IN (1, 2, 3, 4)
        THROW 51050, 'Invalid trigger aggregation.', 1;

    IF @Threshold IS NULL
        THROW 51051, 'Trigger threshold is required.', 1;

    IF @EvaluationWindowSeconds IS NOT NULL
        AND @EvaluationWindowSeconds <= 0
        THROW 51052, 'Evaluation window must be greater than zero.', 1;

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
        THROW 51053, 'Evaluation window is incompatible with aggregation.', 1;

    IF @RecoveryThreshold IS NOT NULL
    BEGIN

        IF @Operator IN (3, 4)
            THROW 51054, 'Recovery threshold is not supported for this operator.', 1;

        IF @Operator IN (1, 5)
            AND @RecoveryThreshold >= @Threshold
            THROW 51055, 'Recovery threshold must be lower than threshold.', 1;

        IF @Operator IN (2, 6)
            AND @RecoveryThreshold <= @Threshold
            THROW 51056, 'Recovery threshold must be greater than threshold.', 1;

    END;

    UPDATE [monitoring].[Triggers]
    SET
        [Name] = @Name,
        [Severity] = @Severity,
        [Operator] = @Operator,
        [Aggregation] = @Aggregation,
        [Threshold] = @Threshold,
        [RecoveryThreshold] = @RecoveryThreshold,
        [EvaluationWindowSeconds] = @EvaluationWindowSeconds
    WHERE [Id] = @Id
        AND [TemplateId] IS NULL;

    IF @@ROWCOUNT = 0
    BEGIN

        IF EXISTS
        (
            SELECT 1
            FROM [monitoring].[Triggers]
            WHERE [Id] = @Id
                AND [TemplateId] IS NOT NULL
        )
            THROW 51058, 'Inherited triggers must be managed through their template.', 1;

        THROW 51057, 'Trigger not found.', 1;

    END;
END;
GO