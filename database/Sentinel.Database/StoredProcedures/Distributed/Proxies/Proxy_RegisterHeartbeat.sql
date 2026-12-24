CREATE PROCEDURE [distributed].[Proxy_RegisterHeartbeat]
    @Id BIGINT,
    @CredentialId BIGINT,
    @SoftwareVersion NVARCHAR(64),
    @Status INT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @SoftwareVersion =
        NULLIF(TRIM(@SoftwareVersion), N'');

    IF @SoftwareVersion IS NULL
        THROW 56016, 'Software version is required.', 1;

    IF @Status IS NULL OR @Status NOT IN (1, 3)
        THROW 56017, 'Heartbeat status must be Online or Degraded.', 1;

    DECLARE @NowUtc DATETIME2(7) =
        SYSUTCDATETIME();

    UPDATE P
    SET
        P.[SoftwareVersion] = @SoftwareVersion,
        P.[Status] = @Status,

        P.[LastSeenAtUtc] =
            CASE
                WHEN P.[LastSeenAtUtc] > @NowUtc
                    THEN P.[LastSeenAtUtc]
                ELSE @NowUtc
            END

    FROM [distributed].[Proxies] AS P

    INNER JOIN [security].[Credentials] AS C
        ON C.[Id] = P.[CredentialId]

    WHERE
        P.[Id] = @Id
        AND P.[IsEnabled] = 1
        AND P.[CredentialId] = @CredentialId
        AND C.[IsEnabled] = 1
        AND C.[CredentialType] IN (7, 8);

    IF @@ROWCOUNT = 0
        THROW 56018, 'Proxy is unavailable or its credential is invalid.', 1;

    SELECT
        [Id],
        [Status],
        [LastSeenAtUtc],
        [HeartbeatIntervalSeconds],
        [ConfigurationVersion],
        [AppliedConfigurationVersion],

        CAST
        (
            CASE
                WHEN [AppliedConfigurationVersion] IS NULL
                    OR [AppliedConfigurationVersion]
                        < [ConfigurationVersion]
                THEN 1
                ELSE 0
            END AS BIT
        ) AS [NeedsSynchronization]

    FROM [distributed].[Proxies]
    WHERE [Id] = @Id;
END;
GO