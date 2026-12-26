CREATE PROCEDURE [discovery].[DiscoveredService_GetById]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        S.[Id],
        S.[DiscoveryRuleId],
        S.[DiscoveredHostId],
        S.[DiscoveryCheckId],
        S.[ServiceName],
        S.[ServiceValue],
        S.[Status],
        S.[ConsecutiveFailures],
        S.[FirstSeenAtUtc],
        S.[LastSeenAtUtc],
        S.[LastCheckedAtUtc],
        S.[LastStatusChangeAtUtc],
        S.[LastError],

        H.[IpAddress],
        H.[DnsName],
        H.[HostId],

        C.[Name] AS [DiscoveryCheckName],
        C.[CheckType],
        C.[Port],
        C.[IsEnabled] AS [DiscoveryCheckIsEnabled],

        R.[Name] AS [DiscoveryRuleName],
        R.[ProxyId],
        R.[IsEnabled] AS [DiscoveryRuleIsEnabled]

    FROM [discovery].[DiscoveredServices] AS S

    INNER JOIN [discovery].[DiscoveredHosts] AS H
        ON H.[DiscoveryRuleId] = S.[DiscoveryRuleId]
        AND H.[Id] = S.[DiscoveredHostId]

    INNER JOIN [discovery].[DiscoveryChecks] AS C
        ON C.[DiscoveryRuleId] = S.[DiscoveryRuleId]
        AND C.[Id] = S.[DiscoveryCheckId]

    INNER JOIN [discovery].[DiscoveryRules] AS R
        ON R.[Id] = S.[DiscoveryRuleId]

    WHERE S.[Id] = @Id;
END;
GO