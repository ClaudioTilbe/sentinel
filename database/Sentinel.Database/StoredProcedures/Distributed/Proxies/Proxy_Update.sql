CREATE PROCEDURE [distributed].[Proxy_Update]
    @Id BIGINT,
    @Name NVARCHAR(128),
    @DisplayName NVARCHAR(256),
    @Mode INT,
    @Description NVARCHAR(1024) = NULL,
    @Address NVARCHAR(255) = NULL,
    @Port INT = NULL,
    @CredentialId BIGINT = NULL,
    @HeartbeatIntervalSeconds INT = 30
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');
    SET @DisplayName = NULLIF(TRIM(@DisplayName), N'');
    SET @Description = NULLIF(TRIM(@Description), N'');
    SET @Address = NULLIF(TRIM(@Address), N'');

    IF @Name IS NULL
        THROW 56001, 'Proxy name is required.', 1;

    IF @DisplayName IS NULL
        THROW 56002, 'Proxy display name is required.', 1;

    IF @Mode IS NULL OR @Mode NOT IN (1, 2)
        THROW 56003, 'Invalid proxy mode.', 1;

    IF @Port IS NOT NULL
        AND @Port NOT BETWEEN 1 AND 65535
        THROW 56004, 'Invalid proxy port.', 1;

    IF @Mode = 2
        AND (@Address IS NULL OR @Port IS NULL)
        THROW 56005, 'Passive proxy requires an address and port.', 1;

    IF @HeartbeatIntervalSeconds IS NULL
        OR @HeartbeatIntervalSeconds <= 0
        THROW 56006, 'Invalid heartbeat interval.', 1;

    DECLARE @CurrentVersion BIGINT;
    DECLARE @ConfigurationChanged BIT = 0;
    DECLARE @ConnectionChanged BIT = 0;
    DECLARE @OwnTransaction BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT
            @CurrentVersion = [ConfigurationVersion]
        FROM [distributed].[Proxies]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @Id;

        IF @CurrentVersion IS NULL
            THROW 56014, 'Proxy does not exist.', 1;

        IF @CredentialId IS NOT NULL
            AND NOT EXISTS
            (
                SELECT 1
                FROM [security].[Credentials] WITH (HOLDLOCK)
                WHERE
                    [Id] = @CredentialId
                    AND [IsEnabled] = 1
                    AND [CredentialType] IN (7, 8)
            )
            THROW 56008, 'Invalid or unavailable distributed node credential.', 1;

        IF EXISTS
        (
            SELECT
                CONVERT(VARBINARY(MAX), [Address]),
                [Port],
                [Mode],
                [CredentialId]
            FROM [distributed].[Proxies]
            WHERE [Id] = @Id

            EXCEPT

            SELECT
                CONVERT(VARBINARY(MAX), @Address),
                @Port,
                @Mode,
                @CredentialId
        )
            SET @ConnectionChanged = 1;

        IF @ConnectionChanged = 1
            OR EXISTS
            (
                SELECT 1
                FROM [distributed].[Proxies]
                WHERE
                    [Id] = @Id
                    AND [HeartbeatIntervalSeconds]
                        <> @HeartbeatIntervalSeconds
            )
            SET @ConfigurationChanged = 1;

        IF @ConfigurationChanged = 1
            AND @CurrentVersion = 9223372036854775807
            THROW 56015, 'Configuration version limit reached.', 1;

        UPDATE [distributed].[Proxies]
        SET
            [Name] = @Name,
            [DisplayName] = @DisplayName,
            [Description] = @Description,
            [Address] = @Address,
            [Port] = @Port,
            [Mode] = @Mode,
            [CredentialId] = @CredentialId,
            [HeartbeatIntervalSeconds] =
                @HeartbeatIntervalSeconds,

            [ConfigurationVersion] =
                @CurrentVersion + @ConfigurationChanged,

            [AppliedConfigurationVersion] =
                CASE
                    WHEN @ConnectionChanged = 1 THEN NULL
                    ELSE [AppliedConfigurationVersion]
                END,

            [LastConfigurationSyncAtUtc] =
                CASE
                    WHEN @ConnectionChanged = 1 THEN NULL
                    ELSE [LastConfigurationSyncAtUtc]
                END,

            [Status] =
                CASE
                    WHEN @ConnectionChanged = 1 THEN 0
                    ELSE [Status]
                END,

            [UpdatedAtUtc] = SYSUTCDATETIME()

        WHERE [Id] = @Id;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            @CurrentVersion + @ConfigurationChanged
                AS [ConfigurationVersion],
            @ConfigurationChanged AS [ConfigurationChanged],
            @ConnectionChanged AS [ConnectionChanged];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1
            AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 56009, 'Proxy name or registration identifier already exists.', 1;

        THROW;

    END CATCH;
END;
GO