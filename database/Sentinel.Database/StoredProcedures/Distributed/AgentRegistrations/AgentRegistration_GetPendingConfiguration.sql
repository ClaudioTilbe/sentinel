CREATE PROCEDURE [distributed].[AgentRegistration_GetPendingConfiguration]
    @ProxyId BIGINT = NULL,
    @BatchSize INT = 100
AS
BEGIN
    SET NOCOUNT ON;

    IF @BatchSize IS NULL
        OR @BatchSize NOT BETWEEN 1 AND 10000
        THROW 56020, 'Batch size must be between 1 and 10000.', 1;

    SELECT TOP (@BatchSize)
        A.[Id],
        A.[HostId],
        A.[RegistrationId],
        A.[CredentialId],
        A.[MachineName],
        A.[SoftwareVersion],
        A.[Status],
        A.[HeartbeatIntervalSeconds],
        A.[ConfigurationVersion],
        A.[AppliedConfigurationVersion],
        A.[LastSeenAtUtc],
        A.[LastConfigurationSyncAtUtc],

        H.[Name] AS [HostName],
        H.[ProxyId]

    FROM [distributed].[AgentRegistrations] AS A

    INNER JOIN [monitoring].[Hosts] AS H
        ON H.[Id] = A.[HostId]

    INNER JOIN [security].[Credentials] AS C
        ON C.[Id] = A.[CredentialId]

    LEFT JOIN [distributed].[Proxies] AS P
        ON P.[Id] = H.[ProxyId]

    WHERE
        A.[IsEnabled] = 1
        AND H.[IsEnabled] = 1
        AND C.[IsEnabled] = 1
        AND C.[CredentialType] IN (7, 8)

        AND
        (
            A.[AppliedConfigurationVersion] IS NULL
            OR A.[AppliedConfigurationVersion]
                < A.[ConfigurationVersion]
        )

        AND
        (
            (
                @ProxyId IS NULL
                AND H.[ProxyId] IS NULL
            )
            OR
            (
                H.[ProxyId] = @ProxyId
                AND P.[IsEnabled] = 1
            )
        )

    ORDER BY
        A.[LastConfigurationSyncAtUtc],
        A.[Id];
END;
GO