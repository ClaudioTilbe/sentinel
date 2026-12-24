CREATE PROCEDURE [templates].[TemplateTrigger_GetById]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [Id],
        [TemplateId],
        [Name],
        [Severity],
        [Operator],
        [Aggregation],
        [Threshold],
        [RecoveryThreshold],
        [EvaluationWindowSeconds],
        [IsEnabled]
    FROM [templates].[TemplateTriggers]
    WHERE [Id] = @Id;
END;
GO