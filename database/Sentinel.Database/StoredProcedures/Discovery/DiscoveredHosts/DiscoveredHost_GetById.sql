CREATE PROCEDURE [discovery].[DiscoveredHost_GetById]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        D.[Id],
        D.[DiscoveryRuleId],
        D.[HostId],
        D.[IpAddress],
        D.[DnsName],
        D.[MacAddress],
        D.[SystemName],
        D.[SystemDescription],
        D.[Status],
        D.[ConsecutiveFailures],
        D.[FirstSeenAtUtc],
        D.[LastSeenAtUtc],
        D.[LastCheckedAtUtc],
        D.[LastStatusChangeAtUtc],
        D.[ImportedAtUtc],

        R.[Name] AS [DiscoveryRuleName],
        R.[ProxyId],
        R.[IsEnabled] AS [DiscoveryRuleIsEnabled],

        H.[Name] AS [HostName],
        H.[DisplayName] AS [HostDisplayName],
        H.[IsEnabled] AS [HostIsEnabled],

        (
            SELECT COUNT_BIG(*)
            FROM [discovery].[DiscoveredServices] AS S
            WHERE S.[DiscoveredHostId] = D.[Id]
        ) AS [DiscoveredServiceCount]

    FROM [discovery].[DiscoveredHosts] AS D

    INNER JOIN [discovery].[DiscoveryRules] AS R
        ON R.[Id] = D.[DiscoveryRuleId]

    LEFT JOIN [monitoring].[Hosts] AS H
        ON H.[Id] = D.[HostId]

    WHERE D.[Id] = @Id;
END;
GO