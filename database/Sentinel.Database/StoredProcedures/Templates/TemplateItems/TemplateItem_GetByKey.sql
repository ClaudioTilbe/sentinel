CREATE PROCEDURE [templates].[TemplateItem_GetByKey]
    @TemplateId BIGINT,
    @Key NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;

    SET @Key = NULLIF(TRIM(@Key), N'');

    IF @Key IS NULL
        THROW 55011, 'Template item key is required.', 1;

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
    WHERE
        [TemplateId] = @TemplateId
        AND [Key] = @Key;
END;
GO