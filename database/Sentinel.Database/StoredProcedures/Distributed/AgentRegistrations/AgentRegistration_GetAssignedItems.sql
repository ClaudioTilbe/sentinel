CREATE PROCEDURE [distributed].[AgentRegistration_GetAssignedItems]
    @Id BIGINT,
    @CredentialId BIGINT,
    @SourceProxyId BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @HostId BIGINT;
    DECLARE @ConfigurationVersion BIGINT;
    DECLARE @HeartbeatIntervalSeconds INT;
    DECLARE @RegistrationId UNIQUEIDENTIFIER;
    DECLARE @OwnTransaction BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT
            @HostId = A.[HostId],

            @ConfigurationVersion =
                A.[ConfigurationVersion],

            @HeartbeatIntervalSeconds =
                A.[HeartbeatIntervalSeconds],

            @RegistrationId =
                A.[RegistrationId]

        FROM [distributed].[AgentRegistrations] AS A
            WITH (HOLDLOCK)

        INNER JOIN [monitoring].[Hosts] AS H
            WITH (HOLDLOCK)
            ON H.[Id] = A.[HostId]

        INNER JOIN [security].[Credentials] AS C
            WITH (HOLDLOCK)
            ON C.[Id] = A.[CredentialId]

        LEFT JOIN [distributed].[Proxies] AS P
            WITH (HOLDLOCK)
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

        IF @HostId IS NULL
            THROW 56031, 'Agent is unavailable or its credential or communication route is invalid.', 1;

        SELECT
            @Id AS [AgentRegistrationId],
            @HostId AS [HostId],
            @RegistrationId AS [RegistrationId],

            @ConfigurationVersion
                AS [ConfigurationVersion],

            @HeartbeatIntervalSeconds
                AS [HeartbeatIntervalSeconds];

        SELECT
            I.[Id],
            I.[HostId],
            I.[Name],
            I.[Key],
            I.[ItemType],
            I.[ValueType],
            I.[ParametersJson],
            I.[Unit],
            I.[IntervalSeconds],
            I.[TimeoutSeconds]

        FROM [monitoring].[Items] AS I
            WITH (HOLDLOCK)

        WHERE
            I.[HostId] = @HostId
            AND I.[ItemType] = 3
            AND I.[IsEnabled] = 1

        ORDER BY I.[Id];

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1
            AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO