CREATE PROCEDURE [discovery].[DiscoveryRule_GetById]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        R.[Id],
        R.[ProxyId],
        R.[Name],
        R.[Description],
        R.[IpRange],
        R.[IntervalSeconds],
        R.[MaxConcurrency],
        R.[Status],
        R.[LastExecutionStartedAtUtc],
        R.[LastExecutionCompletedAtUtc],
        R.[LastSuccessfulExecutionAtUtc],
        R.[LastError],
        R.[IsEnabled],
        R.[CreatedAtUtc],
        R.[UpdatedAtUtc],
        P.[Name] AS [ProxyName],
        P.[IsEnabled] AS [ProxyIsEnabled]

    FROM [discovery].[DiscoveryRules] AS R

    LEFT JOIN [distributed].[Proxies] AS P
        ON P.[Id] = R.[ProxyId]

    WHERE R.[Id] = @Id;
END;
GO