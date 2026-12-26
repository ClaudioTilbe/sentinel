CREATE PROCEDURE [discovery].[DiscoveryRule_Enable]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @CurrentStatus INT;
    DECLARE @IsEnabled BIT;
    DECLARE @OwnTransaction BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT
            @CurrentStatus = [Status],
            @IsEnabled = [IsEnabled]

        FROM [discovery].[DiscoveryRules]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @Id;

        IF @CurrentStatus IS NULL
            THROW 57011, 'Discovery rule does not exist.', 1;

        IF NOT EXISTS
        (
            SELECT 1
            FROM [discovery].[DiscoveryChecks]
                WITH (UPDLOCK, HOLDLOCK)
            WHERE
                [DiscoveryRuleId] = @Id
                AND [IsEnabled] = 1
        )
            THROW 57014, 'Discovery rule requires at least one enabled check.', 1;

        IF @IsEnabled = 0
        BEGIN

            IF @CurrentStatus = 1
                THROW 57012, 'Discovery rule is currently running.', 1;

            UPDATE [discovery].[DiscoveryRules]
            SET
                [IsEnabled] = 1,
                [UpdatedAtUtc] = SYSUTCDATETIME()

            WHERE [Id] = @Id;

        END;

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