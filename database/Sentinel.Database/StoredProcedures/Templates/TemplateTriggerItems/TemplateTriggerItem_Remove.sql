CREATE PROCEDURE [templates].[TemplateTriggerItem_Remove]
    @TemplateId BIGINT,
    @TemplateTriggerId BIGINT,
    @TemplateItemId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @CurrentVersion INT;
    DECLARE @NewVersion INT;
    DECLARE @IsEnabled BIT;
    DECLARE @OwnTransaction BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT
            @CurrentVersion = [Version]
        FROM [templates].[Templates]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @TemplateId;

        IF @CurrentVersion IS NULL
            THROW 55007, 'Template does not exist.', 1;

        SELECT
            @IsEnabled = [IsEnabled]
        FROM [templates].[TemplateTriggers]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE
            [TemplateId] = @TemplateId
            AND [Id] = @TemplateTriggerId;

        IF @IsEnabled IS NULL
            THROW 55033, 'Template trigger does not exist.', 1;

        IF NOT EXISTS
        (
            SELECT 1
            FROM [templates].[TemplateTriggerItems]
                WITH (UPDLOCK, HOLDLOCK)
            WHERE
                [TemplateId] = @TemplateId
                AND [TemplateTriggerId] = @TemplateTriggerId
                AND [TemplateItemId] = @TemplateItemId
        )
            THROW 55040, 'Template trigger item association does not exist.', 1;

        IF @IsEnabled = 1
            AND NOT EXISTS
            (
                SELECT 1
                FROM [templates].[TemplateTriggerItems]
                    WITH (UPDLOCK, HOLDLOCK)
                WHERE
                    [TemplateId] = @TemplateId
                    AND [TemplateTriggerId] = @TemplateTriggerId
                    AND [TemplateItemId] <> @TemplateItemId
            )
            THROW 55041, 'Cannot remove the last item from an enabled template trigger.', 1;

        DELETE FROM [templates].[TemplateTriggerItems]
        WHERE
            [TemplateId] = @TemplateId
            AND [TemplateTriggerId] = @TemplateTriggerId
            AND [TemplateItemId] = @TemplateItemId;

        EXEC [templates].[Template_IncrementVersion]
            @Id = @TemplateId,
            @NewVersion = @NewVersion OUTPUT;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @TemplateId AS [TemplateId],
            @TemplateTriggerId AS [TemplateTriggerId],
            @TemplateItemId AS [TemplateItemId],
            @NewVersion AS [TemplateVersion];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1
            AND XACT_STATE() <> 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        THROW;

    END CATCH;
END;
GO