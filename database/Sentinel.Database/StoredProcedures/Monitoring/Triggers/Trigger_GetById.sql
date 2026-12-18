CREATE PROCEDURE [monitoring].[Trigger_GetById]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [Id],
        [HostId],
        [TemplateId],
        [TemplateTriggerId],
        [Name],
        [Severity],
        [Operator],
        [Aggregation],
        [Threshold],
        [RecoveryThreshold],
        [EvaluationWindowSeconds],
        [IsEnabled]
    FROM [monitoring].[Triggers]
    WHERE [Id] = @Id;
END;
GO