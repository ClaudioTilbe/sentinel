CREATE PROCEDURE [discovery].[DiscoveredService_Delete]
    @DiscoveryRuleId BIGINT,
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @RuleStatus INT;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        --------------------------------------------------------
        -- Lock parent discovery rule.
        --------------------------------------------------------

        SELECT @RuleStatus = [Status]

        FROM [discovery].[DiscoveryRules]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @DiscoveryRuleId;

        IF @RuleStatus IS NULL
            THROW 57011, 'Discovery rule does not exist.', 1;

        IF @RuleStatus = 1
            THROW 57012, 'Discovery rule is currently running.', 1;

        --------------------------------------------------------
        -- Delete discovered service.
        --------------------------------------------------------

        DELETE FROM [discovery].[DiscoveredServices]

        WHERE
            [Id] = @Id
            AND [DiscoveryRuleId] = @DiscoveryRuleId;

        IF @@ROWCOUNT = 0
            THROW 57052, 'Discovered service does not exist.', 1;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT @Id AS [Id];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        IF ERROR_NUMBER() = 547
            THROW 57053, 'Discovered service has existing dependencies.', 1;

        THROW;

    END CATCH;
END;
GO