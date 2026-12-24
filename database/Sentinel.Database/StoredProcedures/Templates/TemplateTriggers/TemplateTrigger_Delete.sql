CREATE PROCEDURE [templates].[TemplateTrigger_Delete]
    @TemplateId BIGINT,
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @CurrentVersion INT;
    DECLARE @NewVersion INT;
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
                [Id] = @Id
                AND [TemplateId] = @TemplateId
        )
            THROW 55033, 'Template trigger does not exist.', 1;

        IF EXISTS
        (
            SELECT 1
            FROM [templates].[TemplateTriggerItems]
                WITH (UPDLOCK, HOLDLOCK)
            WHERE
                [TemplateId] = @TemplateId
                AND [TemplateTriggerId] = @Id
        )
            THROW 55036, 'Template trigger has associated items.', 1;

        IF EXISTS
        (
            SELECT 1
            FROM [monitoring].[Triggers]
                WITH (UPDLOCK, HOLDLOCK)
            WHERE
                [TemplateId] = @TemplateId
                AND [TemplateTriggerId] = @Id
        )
            THROW 55037, 'Template trigger has been applied to hosts.', 1;

        DELETE FROM [templates].[TemplateTriggers]
        WHERE
            [Id] = @Id
            AND [TemplateId] = @TemplateId;

        EXEC [templates].[Template_IncrementVersion]
            @Id = @TemplateId,
            @NewVersion = @NewVersion OUTPUT;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            @NewVersion AS [TemplateVersion];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1
            AND XACT_STATE() <> 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        IF ERROR_NUMBER() = 547
            THROW 55038, 'Template trigger has existing dependencies.', 1;

        THROW;

    END CATCH;
END;
GO