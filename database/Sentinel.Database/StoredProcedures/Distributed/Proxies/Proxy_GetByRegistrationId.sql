CREATE PROCEDURE [distributed].[Proxy_GetByRegistrationId]
    @RegistrationId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;

    IF @RegistrationId IS NULL
        THROW 56010, 'Registration identifier is required.', 1;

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
    WHERE [RegistrationId] = @RegistrationId;
END;
GO