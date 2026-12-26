CREATE PROCEDURE [discovery].[DiscoveryCheck_Disable]
    @DiscoveryRuleId BIGINT,
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @RuleStatus INT;
    DECLARE @RuleIsEnabled BIT;
    DECLARE @CurrentIsEnabled BIT;
    DECLARE @Changed BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT
            @RuleStatus = [Status],
            @RuleIsEnabled = [IsEnabled]

        FROM [discovery].[DiscoveryRules]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @DiscoveryRuleId;

        IF @RuleStatus IS NULL
            THROW 57011, 'Discovery rule does not exist.', 1;

        IF @RuleStatus = 1
            THROW 57012, 'Discovery rule is currently running.', 1;

        SELECT @CurrentIsEnabled = [IsEnabled]

        FROM [discovery].[DiscoveryChecks]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE
            [Id] = @Id
            AND [DiscoveryRuleId] = @DiscoveryRuleId;

        IF @CurrentIsEnabled IS NULL
            THROW 57030, 'Discovery check does not exist.', 1;

        IF @CurrentIsEnabled = 1
        BEGIN

            IF @RuleIsEnabled = 1
                AND NOT EXISTS
                (
                    SELECT 1
                    FROM [discovery].[DiscoveryChecks]
                        WITH (UPDLOCK, HOLDLOCK)
                    WHERE
                        [DiscoveryRuleId] = @DiscoveryRuleId
                        AND [Id] <> @Id
                        AND [IsEnabled] = 1
                )
                THROW 57032, 'Cannot disable the last enabled check of an enabled discovery rule.', 1;

            UPDATE [discovery].[DiscoveryChecks]
            SET [IsEnabled] = 0

            WHERE
                [Id] = @Id
                AND [DiscoveryRuleId] = @DiscoveryRuleId;

            SET @Changed = 1;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            CAST(0 AS BIT) AS [IsEnabled],
            @Changed AS [Changed];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO