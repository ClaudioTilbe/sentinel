CREATE PROCEDURE [templates].[TemplateTriggerItem_GetByItemId]
    @TemplateId BIGINT,
    @TemplateItemId BIGINT,
    @IsEnabled BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        TTI.[TemplateId],
        TTI.[TemplateItemId],
        TTI.[TemplateTriggerId],
        TT.[Name],
        TT.[Severity],
        TT.[Operator],
        TT.[Aggregation],
        TT.[Threshold],
        TT.[RecoveryThreshold],
        TT.[EvaluationWindowSeconds],
        TT.[IsEnabled]
    FROM [templates].[TemplateTriggerItems] AS TTI

    INNER JOIN [templates].[TemplateTriggers] AS TT
        ON TT.[TemplateId] = TTI.[TemplateId]
        AND TT.[Id] = TTI.[TemplateTriggerId]

    WHERE
        TTI.[TemplateId] = @TemplateId
        AND TTI.[TemplateItemId] = @TemplateItemId
        AND
        (
            @IsEnabled IS NULL
            OR TT.[IsEnabled] = @IsEnabled
        )

    ORDER BY
        TT.[Severity] DESC,
        TT.[Name],
        TT.[Id];
END;
GO