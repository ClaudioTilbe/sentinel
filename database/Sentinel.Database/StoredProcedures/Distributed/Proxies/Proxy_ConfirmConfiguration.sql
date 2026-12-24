CREATE PROCEDURE [distributed].[Proxy_ConfirmConfiguration]
    @Id BIGINT,
    @CredentialId BIGINT,
    @AppliedVersion BIGINT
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
            @CurrentVersion = P.[ConfigurationVersion],
            @PreviousAppliedVersion =
                P.[AppliedConfigurationVersion],
            @LastSyncAtUtc =
                P.[LastConfigurationSyncAtUtc]

        FROM [distributed].[Proxies] AS P
            WITH (UPDLOCK, HOLDLOCK)

        INNER JOIN [security].[Credentials] AS C
            WITH (HOLDLOCK)
            ON C.[Id] = P.[CredentialId]

        WHERE
            P.[Id] = @Id
            AND P.[IsEnabled] = 1
            AND P.[CredentialId] = @CredentialId
            AND C.[IsEnabled] = 1
            AND C.[CredentialType] IN (7, 8);

        IF @CurrentVersion IS NULL
            THROW 56018, 'Proxy is unavailable or its credential is invalid.', 1;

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

            UPDATE [distributed].[Proxies]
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
            @Id AS [ProxyId],
            @CurrentVersion AS [ConfigurationVersion],
            @PreviousAppliedVersion
                AS [AppliedConfigurationVersion],
            @LastSyncAtUtc AS [LastConfigurationSyncAtUtc],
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