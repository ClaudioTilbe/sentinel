CREATE PROCEDURE [discovery].[DiscoveredHost_Import]
    @DiscoveryRuleId BIGINT,
    @Id BIGINT,
    @Name NVARCHAR(128),
    @DisplayName NVARCHAR(256),
    @Description NVARCHAR(1024) = NULL,
    @CreateIcmpInterface BIT = 1,
    @IsEnabled BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');
    SET @DisplayName = NULLIF(TRIM(@DisplayName), N'');
    SET @Description = NULLIF(TRIM(@Description), N'');

    IF @Name IS NULL
        THROW 51001, 'Host name is required.', 1;

    IF @DisplayName IS NULL
        THROW 51002, 'Host display name is required.', 1;

    IF @IsEnabled IS NULL
        THROW 51007, 'Enabled flag is required.', 1;

    IF @CreateIcmpInterface IS NULL
        THROW 57041, 'Create interface flag is required.', 1;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @RuleStatus INT;
    DECLARE @ProxyId BIGINT;
    DECLARE @ExistingHostId BIGINT;
    DECLARE @NewHostId BIGINT;
    DECLARE @HostInterfaceId BIGINT;
    DECLARE @IpAddress NVARCHAR(45);
    DECLARE @FirstSeenAtUtc DATETIME2(7);
    DECLARE @ImportedAtUtc DATETIME2(7);

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT
            @RuleStatus = [Status],
            @ProxyId = [ProxyId]

        FROM [discovery].[DiscoveryRules]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @DiscoveryRuleId;

        IF @RuleStatus IS NULL
            THROW 57011, 'Discovery rule does not exist.', 1;

        IF @RuleStatus = 1
            THROW 57012, 'Discovery rule is currently running.', 1;

        SELECT
            @ExistingHostId = [HostId],
            @IpAddress = [IpAddress],
            @FirstSeenAtUtc = [FirstSeenAtUtc]

        FROM [discovery].[DiscoveredHosts]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE
            [Id] = @Id
            AND [DiscoveryRuleId] = @DiscoveryRuleId;

        IF @IpAddress IS NULL
            THROW 57042, 'Discovered host does not exist.', 1;

        IF @ExistingHostId IS NOT NULL
            THROW 57043, 'Discovered host is already imported.', 1;

        SET @ImportedAtUtc = SYSUTCDATETIME();

        IF @ImportedAtUtc < @FirstSeenAtUtc
            THROW 57038, 'Invalid observation timestamp.', 1;

        --------------------------------------------------------
        -- Create monitoring host.
        --------------------------------------------------------

        INSERT INTO [monitoring].[Hosts]
        (
            [ProxyId],
            [Name],
            [DisplayName],
            [Description],
            [IsEnabled]
        )
        VALUES
        (
            @ProxyId,
            @Name,
            @DisplayName,
            @Description,
            @IsEnabled
        );

        SET @NewHostId = CONVERT(BIGINT, SCOPE_IDENTITY());

        --------------------------------------------------------
        -- Create optional ICMP interface.
        --------------------------------------------------------

        IF @CreateIcmpInterface = 1
        BEGIN

            INSERT INTO [monitoring].[HostInterfaces]
            (
                [HostId],
                [CredentialId],
                [Address],
                [Port],
                [InterfaceType],
                [IsPrimary]
            )
            VALUES
            (
                @NewHostId,
                NULL,
                @IpAddress,
                NULL,
                1,
                1
            );

            SET @HostInterfaceId =
                CONVERT(BIGINT, SCOPE_IDENTITY());

        END;

        --------------------------------------------------------
        -- Link discovered host to monitoring host.
        --------------------------------------------------------

        UPDATE [discovery].[DiscoveredHosts]

        SET
            [HostId] = @NewHostId,
            [ImportedAtUtc] = @ImportedAtUtc

        WHERE [Id] = @Id;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [DiscoveredHostId],
            @NewHostId AS [HostId],
            @HostInterfaceId AS [HostInterfaceId],
            @ImportedAtUtc AS [ImportedAtUtc];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 51003, 'Host name already exists.', 1;

        THROW;

    END CATCH;
END;
GO