CREATE PROCEDURE [discovery].[DiscoveryRule_GetByName]
    @Name NVARCHAR(128)
AS
BEGIN
    SET NOCOUNT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');

    IF @Name IS NULL
        THROW 57001, 'Discovery rule name is required.', 1;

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

    WHERE R.[Name] = @Name;
END;
GO