CREATE PROCEDURE [templates].[TemplateTrigger_Enable]
    @TemplateId BIGINT,
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @CurrentVersion INT;
    DECLARE @NewVersion INT;
    DECLARE @IsEnabled BIT;
    DECLARE @Changed BIT = 0;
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
            [Id] = @Id
            AND [TemplateId] = @TemplateId;

        IF @IsEnabled IS NULL
            THROW 55033, 'Template trigger does not exist.', 1;

        IF NOT EXISTS
        (
            SELECT 1
            FROM [templates].[TemplateTriggerItems]
                WITH (UPDLOCK, HOLDLOCK)
            WHERE
                [TemplateId] = @TemplateId
                AND [TemplateTriggerId] = @Id
        )
            THROW 55034, 'Template trigger must have at least one item.', 1;

        IF EXISTS
        (
            SELECT 1
            FROM [templates].[TemplateTriggerItems] AS TTI
            INNER JOIN [templates].[TemplateItems] AS TI
                ON TI.[TemplateId] = TTI.[TemplateId]
                AND TI.[Id] = TTI.[TemplateItemId]
            WHERE
                TTI.[TemplateId] = @TemplateId
                AND TTI.[TemplateTriggerId] = @Id
                AND TI.[ValueType] = 4
        )
            THROW 55035, 'Text items are not supported by numeric triggers.', 1;

        SET @NewVersion = @CurrentVersion;

        IF @IsEnabled = 0
        BEGIN

            UPDATE [templates].[TemplateTriggers]
            SET [IsEnabled] = 1
            WHERE
                [Id] = @Id
                AND [TemplateId] = @TemplateId;

            SET @Changed = 1;

            EXEC [templates].[Template_IncrementVersion]
                @Id = @TemplateId,
                @NewVersion = @NewVersion OUTPUT;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            CAST(1 AS BIT) AS [IsEnabled],
            @Changed AS [Changed],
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