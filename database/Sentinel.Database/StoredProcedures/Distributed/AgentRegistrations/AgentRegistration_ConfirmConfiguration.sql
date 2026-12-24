CREATE PROCEDURE [distributed].[AgentRegistration_ConfirmConfiguration]
    @Id BIGINT,
    @CredentialId BIGINT,
    @AppliedVersion BIGINT,
    @SourceProxyId BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @AppliedVersion IS NULL OR @AppliedVersion <= 0
        THROW 56022, 'Invalid applied configuration version.', 1;

    DECLARE @CurrentVersion BIGINT;
    DECLARE @PreviousAppliedVersion BIGINT;
    DECLARE @LastSyncAtUtc DATETIME2(7);
    DECLARE @NowUtc DATETIME2(7);
    DECLARE @Applied BIT = 0;
    DECLARE @OwnTransaction BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT
            @CurrentVersion = A.[ConfigurationVersion],

            @PreviousAppliedVersion =
                A.[AppliedConfigurationVersion],

            @LastSyncAtUtc =
                A.[LastConfigurationSyncAtUtc]

        FROM [distributed].[AgentRegistrations] AS A
            WITH (UPDLOCK, HOLDLOCK)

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

        IF @CurrentVersion IS NULL
            THROW 56031, 'Agent is unavailable or its credential or communication route is invalid.', 1;

        IF @AppliedVersion > @CurrentVersion
            THROW 56023, 'Applied version exceeds the current configuration version.', 1;

        IF @PreviousAppliedVersion IS NULL
            OR @AppliedVersion > @PreviousAppliedVersion
        BEGIN

            SET @NowUtc = SYSUTCDATETIME();

            SET @LastSyncAtUtc =
                CASE
                    WHEN @LastSyncAtUtc > @NowUtc
                        THEN @LastSyncAtUtc
                    ELSE @NowUtc
                END;

            UPDATE [distributed].[AgentRegistrations]
            SET
                [AppliedConfigurationVersion] =
                    @AppliedVersion,

                [LastConfigurationSyncAtUtc] =
                    @LastSyncAtUtc

            WHERE [Id] = @Id;

            SET @PreviousAppliedVersion = @AppliedVersion;
            SET @Applied = 1;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [AgentRegistrationId],

            @CurrentVersion
                AS [ConfigurationVersion],

            @PreviousAppliedVersion
                AS [AppliedConfigurationVersion],

            @LastSyncAtUtc
                AS [LastConfigurationSyncAtUtc],

            @Applied AS [Applied],

            CAST
            (
                CASE
                    WHEN @PreviousAppliedVersion
                        = @CurrentVersion
                    THEN 1
                    ELSE 0
                END AS BIT
            ) AS [IsSynchronized];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1
            AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO