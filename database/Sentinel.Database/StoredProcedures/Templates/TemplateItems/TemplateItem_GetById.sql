CREATE PROCEDURE [templates].[TemplateItem_GetById]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [Id],
        [TemplateId],
        [Name],
        [Key],
        [ItemType],
        [ValueType],
        [ParametersJson],
        [Unit],
        [IntervalSeconds],
        [TimeoutSeconds],
        [HistoryRetentionDays],
        [IsEnabled]
    FROM [templates].[TemplateItems]
    WHERE [Id] = @Id;
END;
GO