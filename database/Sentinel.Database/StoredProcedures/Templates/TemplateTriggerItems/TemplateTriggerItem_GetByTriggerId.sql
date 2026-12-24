CREATE PROCEDURE [templates].[TemplateTriggerItem_GetByTriggerId]
    @TemplateId BIGINT,
    @TemplateTriggerId BIGINT,
    @IsEnabled BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        TTI.[TemplateId],
        TTI.[TemplateTriggerId],
        TTI.[TemplateItemId],
        TI.[Name],
        TI.[Key],
        TI.[ItemType],
        TI.[ValueType],
        TI.[ParametersJson],
        TI.[Unit],
        TI.[IntervalSeconds],
        TI.[TimeoutSeconds],
        TI.[HistoryRetentionDays],
        TI.[IsEnabled]
    FROM [templates].[TemplateTriggerItems] AS TTI

    INNER JOIN [templates].[TemplateItems] AS TI
        ON TI.[TemplateId] = TTI.[TemplateId]
        AND TI.[Id] = TTI.[TemplateItemId]

    WHERE
        TTI.[TemplateId] = @TemplateId
        AND TTI.[TemplateTriggerId] = @TemplateTriggerId
        AND
        (
            @IsEnabled IS NULL
            OR TI.[IsEnabled] = @IsEnabled
        )

    ORDER BY
        TI.[Name],
        TI.[Id];
END;
GO