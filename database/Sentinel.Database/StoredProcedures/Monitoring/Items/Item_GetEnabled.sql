CREATE PROCEDURE [monitoring].[Item_GetEnabled]
    @ProxyId BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [I].[Id],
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
        [H].[ProxyId],

        [HI].[Address] AS [InterfaceAddress],
        [HI].[Port] AS [InterfacePort],
        [HI].[InterfaceType],
        [HI].[CredentialId]

    FROM [monitoring].[Items] AS [I]

    INNER JOIN [monitoring].[Hosts] AS [H]
        ON [H].[Id] = [I].[HostId]

    LEFT JOIN [monitoring].[HostInterfaces] AS [HI]
        ON [HI].[HostId] = [I].[HostId]
        AND [HI].[Id] = [I].[HostInterfaceId]

    LEFT JOIN [distributed].[Proxies] AS [P]
        ON [P].[Id] = [H].[ProxyId]

    WHERE [I].[IsEnabled] = 1
        AND [H].[IsEnabled] = 1
        AND
        (
            (
                @ProxyId IS NULL
                AND [H].[ProxyId] IS NULL
            )
            OR
            (
                @ProxyId IS NOT NULL
                AND [H].[ProxyId] = @ProxyId
                AND [P].[IsEnabled] = 1
            )
        )

    ORDER BY [I].[Id];
END;
GO