CREATE PROCEDURE [discovery].[DiscoveredHost_Unlink]
    @DiscoveryRuleId BIGINT,
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @RuleStatus INT;
    DECLARE @PreviousHostId BIGINT;
    DECLARE @FirstSeenAtUtc DATETIME2(7);
    DECLARE @Changed BIT = 0;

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
            @PreviousHostId = [HostId],
            @FirstSeenAtUtc = [FirstSeenAtUtc]

        FROM [discovery].[DiscoveredHosts]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE
            [Id] = @Id
            AND [DiscoveryRuleId] = @DiscoveryRuleId;

        IF @FirstSeenAtUtc IS NULL
            THROW 57042, 'Discovered host does not exist.', 1;

        IF @PreviousHostId IS NOT NULL
        BEGIN

            UPDATE [discovery].[DiscoveredHosts]

            SET
                [HostId] = NULL,
                [ImportedAtUtc] = NULL

            WHERE [Id] = @Id;

            SET @Changed = 1;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [DiscoveredHostId],
            @PreviousHostId AS [PreviousHostId],
            @Changed AS [Changed];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO