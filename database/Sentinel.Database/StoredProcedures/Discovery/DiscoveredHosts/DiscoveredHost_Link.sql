CREATE PROCEDURE [discovery].[DiscoveredHost_Link]
    @DiscoveryRuleId BIGINT,
    @Id BIGINT,
    @HostId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @RuleStatus INT;
    DECLARE @RuleProxyId BIGINT;
    DECLARE @HostProxyId BIGINT;
    DECLARE @ExistingHostId BIGINT;
    DECLARE @FirstSeenAtUtc DATETIME2(7);
    DECLARE @ImportedAtUtc DATETIME2(7);
    DECLARE @Changed BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT
            @RuleStatus = [Status],
            @RuleProxyId = [ProxyId]

        FROM [discovery].[DiscoveryRules]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @DiscoveryRuleId;

        IF @RuleStatus IS NULL
            THROW 57011, 'Discovery rule does not exist.', 1;

        IF @RuleStatus = 1
            THROW 57012, 'Discovery rule is currently running.', 1;

        SELECT
            @ExistingHostId = [HostId],
            @FirstSeenAtUtc = [FirstSeenAtUtc],
            @ImportedAtUtc = [ImportedAtUtc]

        FROM [discovery].[DiscoveredHosts]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE
            [Id] = @Id
            AND [DiscoveryRuleId] = @DiscoveryRuleId;

        IF @FirstSeenAtUtc IS NULL
            THROW 57042, 'Discovered host does not exist.', 1;

        IF @ExistingHostId IS NOT NULL
            AND @ExistingHostId <> @HostId
            THROW 57043, 'Discovered host is already imported.', 1;

        SELECT @HostProxyId = [ProxyId]

        FROM [monitoring].[Hosts]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @HostId;

        IF @@ROWCOUNT = 0
            THROW 51006, 'Host does not exist.', 1;

        IF EXISTS
        (
            SELECT @RuleProxyId
            EXCEPT
            SELECT @HostProxyId
        )
            THROW 57044, 'Host and discovery rule belong to different monitoring contexts.', 1;

        IF @ExistingHostId IS NULL
        BEGIN

            SET @ImportedAtUtc = SYSUTCDATETIME();

            IF @ImportedAtUtc < @FirstSeenAtUtc
                THROW 57038, 'Invalid observation timestamp.', 1;

            UPDATE [discovery].[DiscoveredHosts]

            SET
                [HostId] = @HostId,
                [ImportedAtUtc] = @ImportedAtUtc

            WHERE [Id] = @Id;

            SET @Changed = 1;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [DiscoveredHostId],
            @HostId AS [HostId],
            @ImportedAtUtc AS [ImportedAtUtc],
            @Changed AS [Changed];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO