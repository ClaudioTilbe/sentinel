CREATE PROCEDURE [discovery].[DiscoveredService_GetByHostAndCheck]
    @DiscoveredHostId BIGINT,
    @DiscoveryCheckId BIGINT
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

        C.[Name] AS [DiscoveryCheckName],
        C.[CheckType],
        C.[Port],
        C.[IsEnabled] AS [DiscoveryCheckIsEnabled]

    FROM [discovery].[DiscoveredServices] AS S

    INNER JOIN [discovery].[DiscoveryChecks] AS C
        ON C.[DiscoveryRuleId] = S.[DiscoveryRuleId]
        AND C.[Id] = S.[DiscoveryCheckId]

    WHERE
        S.[DiscoveredHostId] = @DiscoveredHostId
        AND S.[DiscoveryCheckId] = @DiscoveryCheckId;
END;
GO