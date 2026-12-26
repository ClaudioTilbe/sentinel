CREATE PROCEDURE [discovery].[DiscoveredHost_GetByHostId]
    @HostId BIGINT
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
        R.[IsEnabled] AS [DiscoveryRuleIsEnabled]

    FROM [discovery].[DiscoveredHosts] AS D

    INNER JOIN [discovery].[DiscoveryRules] AS R
        ON R.[Id] = D.[DiscoveryRuleId]

    WHERE D.[HostId] = @HostId

    ORDER BY D.[LastSeenAtUtc] DESC, D.[Id];
END;
GO