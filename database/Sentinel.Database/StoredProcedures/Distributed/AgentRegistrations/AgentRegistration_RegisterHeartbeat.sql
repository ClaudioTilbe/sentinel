CREATE PROCEDURE [distributed].[AgentRegistration_RegisterHeartbeat]
    @Id BIGINT,
    @CredentialId BIGINT,
    @MachineName NVARCHAR(255),
    @OperatingSystem NVARCHAR(256),
    @Architecture NVARCHAR(64),
    @SoftwareVersion NVARCHAR(64),
    @Status INT = 1,
    @SourceProxyId BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @MachineName =
        NULLIF(TRIM(@MachineName), N'');

    SET @OperatingSystem =
        NULLIF(TRIM(@OperatingSystem), N'');

    SET @Architecture =
        NULLIF(TRIM(@Architecture), N'');

    SET @SoftwareVersion =
        NULLIF(TRIM(@SoftwareVersion), N'');

    IF @MachineName IS NULL
        THROW 56028, 'Machine name is required.', 1;

    IF @OperatingSystem IS NULL
        THROW 56029, 'Operating system is required.', 1;

    IF @Architecture IS NULL
        THROW 56030, 'Machine architecture is required.', 1;

    IF @SoftwareVersion IS NULL
        THROW 56016, 'Software version is required.', 1;

    IF @Status IS NULL OR @Status NOT IN (1, 3)
        THROW 56017, 'Heartbeat status must be Online or Degraded.', 1;

    DECLARE @NowUtc DATETIME2(7) =
        SYSUTCDATETIME();

    UPDATE A
    SET
        A.[MachineName] = @MachineName,
        A.[OperatingSystem] = @OperatingSystem,
        A.[Architecture] = @Architecture,
        A.[SoftwareVersion] = @SoftwareVersion,
        A.[Status] = @Status,

        A.[LastSeenAtUtc] =
            CASE
                WHEN A.[LastSeenAtUtc] > @NowUtc
                    THEN A.[LastSeenAtUtc]
                ELSE @NowUtc
            END

    OUTPUT
        INSERTED.[Id],
        INSERTED.[HostId],
        INSERTED.[Status],
        INSERTED.[LastSeenAtUtc],
        INSERTED.[HeartbeatIntervalSeconds],
        INSERTED.[ConfigurationVersion],
        INSERTED.[AppliedConfigurationVersion],

        CAST
        (
            CASE
                WHEN INSERTED.[AppliedConfigurationVersion] IS NULL
                    OR INSERTED.[AppliedConfigurationVersion]
                        < INSERTED.[ConfigurationVersion]
                THEN 1
                ELSE 0
            END AS BIT
        ) AS [NeedsSynchronization]

    FROM [distributed].[AgentRegistrations] AS A

    INNER JOIN [monitoring].[Hosts] AS H
        ON H.[Id] = A.[HostId]

    INNER JOIN [security].[Credentials] AS C
        ON C.[Id] = A.[CredentialId]

    LEFT JOIN [distributed].[Proxies] AS P
        ON P.[Id] = H.[ProxyId]

    WHERE
        A.[Id] = @Id
        AND A.[IsEnabled] = 1
        AND H.[IsEnabled] = 1
        AND A.[CredentialId] = @CredentialId
        AND C.[IsEnabled] = 1
        AND C.[CredentialType] IN (7, 8)

        AND
        (
            (
                H.[ProxyId] IS NULL
                AND @SourceProxyId IS NULL
            )
            OR
            (
                H.[ProxyId] = @SourceProxyId
                AND P.[IsEnabled] = 1
            )
        );

    IF @@ROWCOUNT = 0
        THROW 56031, 'Agent is unavailable or its credential or communication route is invalid.', 1;
END;
GO