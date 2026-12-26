CREATE PROCEDURE [discovery].[DiscoveredHost_Delete]
    @DiscoveryRuleId BIGINT,
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @RuleStatus INT;
    DECLARE @HostId BIGINT;
    DECLARE @FirstSeenAtUtc DATETIME2(7);

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT @RuleStatus = [Status]

        FROM [discovery].[DiscoveryRules]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @DiscoveryRuleId;

        IF @RuleStatus IS NULL
            THROW 57011, 'Discovery rule does not exist.', 1;

        IF @RuleStatus = 1
            THROW 57012, 'Discovery rule is currently running.', 1;

        SELECT
            @HostId = [HostId],
            @FirstSeenAtUtc = [FirstSeenAtUtc]

        FROM [discovery].[DiscoveredHosts]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE
            [Id] = @Id
            AND [DiscoveryRuleId] = @DiscoveryRuleId;

        IF @FirstSeenAtUtc IS NULL
            THROW 57042, 'Discovered host does not exist.', 1;

        IF @HostId IS NOT NULL
            THROW 57045, 'Cannot delete an imported discovered host.', 1;

        IF EXISTS
        (
            SELECT 1

            FROM [discovery].[DiscoveredServices]
                WITH (UPDLOCK, HOLDLOCK)

            WHERE [DiscoveredHostId] = @Id
        )
            THROW 57046, 'Discovered host has associated services.', 1;

        DELETE FROM [discovery].[DiscoveredHosts]

        WHERE
            [Id] = @Id
            AND [DiscoveryRuleId] = @DiscoveryRuleId;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT @Id AS [Id];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        IF ERROR_NUMBER() = 547
            THROW 57047, 'Discovered host has existing dependencies.', 1;

        THROW;

    END CATCH;
END;
GO