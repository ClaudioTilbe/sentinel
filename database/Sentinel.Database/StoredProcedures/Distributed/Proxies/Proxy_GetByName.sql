CREATE PROCEDURE [distributed].[Proxy_GetByName]
    @Name NVARCHAR(128)
AS
BEGIN
    SET NOCOUNT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');

    IF @Name IS NULL
        THROW 56001, 'Proxy name is required.', 1;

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
    WHERE [Name] = @Name;
END;
GO