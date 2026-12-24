CREATE PROCEDURE [distributed].[Proxy_GetPendingConfiguration]
    @Mode INT = NULL,
    @BatchSize INT = 100
AS
BEGIN
    SET NOCOUNT ON;

    IF @Mode IS NOT NULL
        AND @Mode NOT IN (1, 2)
        THROW 56003, 'Invalid proxy mode.', 1;

    IF @BatchSize IS NULL
        OR @BatchSize NOT BETWEEN 1 AND 10000
        THROW 56020, 'Batch size must be between 1 and 10000.', 1;

    SELECT TOP (@BatchSize)
        P.[Id],
        P.[RegistrationId],
        P.[CredentialId],
        P.[Name],
        P.[Address],
        P.[Port],
        P.[Mode],
        P.[Status],
        P.[ConfigurationVersion],
        P.[AppliedConfigurationVersion],
        P.[LastSeenAtUtc],
        P.[LastConfigurationSyncAtUtc]

    FROM [distributed].[Proxies] AS P

    INNER JOIN [security].[Credentials] AS C
        ON C.[Id] = P.[CredentialId]

    WHERE
        P.[IsEnabled] = 1
        AND C.[IsEnabled] = 1
        AND C.[CredentialType] IN (7, 8)
        AND
        (
            P.[AppliedConfigurationVersion] IS NULL
            OR P.[AppliedConfigurationVersion]
                < P.[ConfigurationVersion]
        )
        AND
        (
            @Mode IS NULL
            OR P.[Mode] = @Mode
        )

    ORDER BY
        P.[LastConfigurationSyncAtUtc],
        P.[Id];
END;
GO