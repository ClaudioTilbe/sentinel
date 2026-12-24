CREATE PROCEDURE [templates].[TemplateTriggerItem_Exists]
    @TemplateId BIGINT,
    @TemplateTriggerId BIGINT,
    @TemplateItemId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        CAST
        (
            CASE
                WHEN EXISTS
                (
                    SELECT 1
                    FROM [templates].[TemplateTriggerItems]
                    WHERE
                        [TemplateId] = @TemplateId
                        AND [TemplateTriggerId] = @TemplateTriggerId
                        AND [TemplateItemId] = @TemplateItemId
                )
                THEN 1
                ELSE 0
            END
            AS BIT
        ) AS [Exists];
END;
GO