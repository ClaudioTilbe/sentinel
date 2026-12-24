CREATE PROCEDURE [distributed].[Proxy_GetById]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [Id],
        [RegistrationId],
        [CredentialId],
        [Name],
        [DisplayName],
        [Description],
        [Address],
        [Port],
        [Mode],
        [SoftwareVersion],
        [Status],
        [HeartbeatIntervalSeconds],
        [ConfigurationVersion],
        [AppliedConfigurationVersion],
        [LastSeenAtUtc],
        [LastConfigurationSyncAtUtc],
        [IsEnabled],
        [CreatedAtUtc],
        [UpdatedAtUtc]
    FROM [distributed].[Proxies]
    WHERE [Id] = @Id;
END;
GO