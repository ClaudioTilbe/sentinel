CREATE PROCEDURE [monitoring].[TriggerItem_Remove]
    @TriggerId BIGINT,
    @ItemId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY

        BEGIN TRANSACTION;

        DECLARE @ExistingTriggerId BIGINT;
        DECLARE @TemplateId BIGINT;
        DECLARE @IsEnabled BIT;

        SELECT
            @ExistingTriggerId = [Id],
            @TemplateId = [TemplateId],
            @IsEnabled = [IsEnabled]
        FROM [monitoring].[Triggers] WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @TriggerId;

        IF @ExistingTriggerId IS NULL
            THROW 51057, 'Trigger not found.', 1;

        IF @TemplateId IS NOT NULL
            THROW 51058, 'Inherited triggers must be managed through their template.', 1;

        IF NOT EXISTS
        (
            SELECT 1
            FROM [monitoring].[TriggerItems] WITH (UPDLOCK, HOLDLOCK)
            WHERE [TriggerId] = @TriggerId
                AND [ItemId] = @ItemId
        )
            THROW 51063, 'Trigger item association not found.', 1;

        IF @IsEnabled = 1
            AND NOT EXISTS
            (
                SELECT 1
                FROM [monitoring].[TriggerItems] WITH (UPDLOCK, HOLDLOCK)
                WHERE [TriggerId] = @TriggerId
                    AND [ItemId] <> @ItemId
            )
            THROW 51064, 'Cannot remove the last item from an enabled trigger.', 1;

        DELETE FROM [monitoring].[TriggerItems]
        WHERE [TriggerId] = @TriggerId
            AND [ItemId] = @ItemId;

        IF @@ROWCOUNT = 0
            THROW 51063, 'Trigger item association not found.', 1;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO