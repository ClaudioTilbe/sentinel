CREATE PROCEDURE [templates].[TemplateTriggerItem_Add]
    @TemplateId BIGINT,
    @TemplateTriggerId BIGINT,
    @TemplateItemId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @CurrentVersion INT;
    DECLARE @NewVersion INT;
    DECLARE @ValueType INT;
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

        IF NOT EXISTS
        (
            SELECT 1
            FROM [templates].[TemplateTriggers]
                WITH (UPDLOCK, HOLDLOCK)
            WHERE
                [TemplateId] = @TemplateId
                AND [Id] = @TemplateTriggerId
        )
            THROW 55033, 'Template trigger does not exist.', 1;

        SELECT
            @ValueType = [ValueType]
        FROM [templates].[TemplateItems]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE
            [TemplateId] = @TemplateId
            AND [Id] = @TemplateItemId;

        IF @ValueType IS NULL
            THROW 55019, 'Template item does not exist.', 1;

        IF @ValueType = 4
            THROW 55035, 'Text items are not supported by numeric triggers.', 1;

        IF EXISTS
        (
            SELECT 1
            FROM [templates].[TemplateTriggerItems]
                WITH (UPDLOCK, HOLDLOCK)
            WHERE
                [TemplateId] = @TemplateId
                AND [TemplateTriggerId] = @TemplateTriggerId
                AND [TemplateItemId] = @TemplateItemId
        )
            THROW 55039, 'Template item is already associated with the trigger.', 1;

        INSERT INTO [templates].[TemplateTriggerItems]
        (
            [TemplateId],
            [TemplateTriggerId],
            [TemplateItemId]
        )
        VALUES
        (
            @TemplateId,
            @TemplateTriggerId,
            @TemplateItemId
        );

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

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 55039, 'Template item is already associated with the trigger.', 1;

        THROW;

    END CATCH;
END;
GO