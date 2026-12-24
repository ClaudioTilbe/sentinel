CREATE PROCEDURE [distributed].[AgentRegistration_GetByHostId]
    @HostId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        A.[Id],
        A.[HostId],
        A.[RegistrationId],
        A.[CredentialId],
        A.[MachineName],
        A.[OperatingSystem],
        A.[Architecture],
        A.[SoftwareVersion],
        A.[Status],
        A.[HeartbeatIntervalSeconds],
        A.[ConfigurationVersion],
        A.[AppliedConfigurationVersion],
        A.[LastSeenAtUtc],
        A.[LastConfigurationSyncAtUtc],
        A.[IsEnabled],
        A.[RegisteredAtUtc],
        A.[UpdatedAtUtc],
        H.[Name] AS [HostName],
        H.[DisplayName] AS [HostDisplayName],
        H.[IsEnabled] AS [HostIsEnabled],
        H.[ProxyId]

    FROM [distributed].[AgentRegistrations] AS A

    INNER JOIN [monitoring].[Hosts] AS H
        ON H.[Id] = A.[HostId]

    WHERE A.[HostId] = @HostId;
END;
GO