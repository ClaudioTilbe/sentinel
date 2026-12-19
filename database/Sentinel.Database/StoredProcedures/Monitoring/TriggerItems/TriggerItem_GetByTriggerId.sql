CREATE PROCEDURE [monitoring].[TriggerItem_GetByTriggerId]
    @TriggerId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [TI].[TriggerId],
        [TI].[ItemId],

        [I].[HostId],
        [I].[HostInterfaceId],
        [I].[TemplateId],
        [I].[TemplateItemId],
        [I].[Name],
        [I].[Key],
        [I].[ItemType],
        [I].[ValueType],
        [I].[ParametersJson],
        [I].[Unit],
        [I].[IntervalSeconds],
        [I].[TimeoutSeconds],
        [I].[HistoryRetentionDays],
        [I].[IsEnabled],

        [H].[Name] AS [HostName],
        [H].[DisplayName] AS [HostDisplayName],
        [H].[IsEnabled] AS [HostIsEnabled]

    FROM [monitoring].[TriggerItems] AS [TI]

    INNER JOIN [monitoring].[Items] AS [I]
        ON [I].[Id] = [TI].[ItemId]

    INNER JOIN [monitoring].[Hosts] AS [H]
        ON [H].[Id] = [I].[HostId]

    WHERE [TI].[TriggerId] = @TriggerId

    ORDER BY
        [I].[HostId],
        [I].[Name],
        [I].[Id];
END;
GO