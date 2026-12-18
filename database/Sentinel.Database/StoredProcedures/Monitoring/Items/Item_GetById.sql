CREATE PROCEDURE [monitoring].[Item_GetById]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [Id],
        [HostId],
        [HostInterfaceId],
        [TemplateId],
        [TemplateItemId],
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
    FROM [monitoring].[Items]
    WHERE [Id] = @Id;
END;
GO