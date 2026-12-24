CREATE PROCEDURE [templates].[HostTemplate_Unlink]
    @HostId BIGINT,
    @TemplateId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @DetachedItems BIGINT = 0;
    DECLARE @DetachedTriggers BIGINT = 0;
    DECLARE @OwnTransaction BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        IF NOT EXISTS
        (
            SELECT 1
            FROM [templates].[Templates]
                WITH (UPDLOCK, HOLDLOCK)
            WHERE [Id] = @TemplateId
        )
            THROW 55007, 'Template does not exist.', 1;

        IF NOT EXISTS
        (
            SELECT 1
            FROM [monitoring].[Hosts]
                WITH (UPDLOCK, HOLDLOCK)
            WHERE [Id] = @HostId
        )
            THROW 51006, 'Host does not exist.', 1;

        IF NOT EXISTS
        (
            SELECT 1
            FROM [templates].[HostTemplates]
                WITH (UPDLOCK, HOLDLOCK)
            WHERE
                [HostId] = @HostId
                AND [TemplateId] = @TemplateId
        )
            THROW 55043, 'Host template association does not exist.', 1;

        --------------------------------------------------------
        -- 1. Detach inherited items.
        --------------------------------------------------------

        UPDATE [monitoring].[Items]
        SET
            [TemplateId] = NULL,
            [TemplateItemId] = NULL
        WHERE
            [HostId] = @HostId
            AND [TemplateId] = @TemplateId;

        SET @DetachedItems = ROWCOUNT_BIG();

        --------------------------------------------------------
        -- 2. Detach inherited triggers.
        --------------------------------------------------------

        UPDATE [monitoring].[Triggers]
        SET
            [TemplateId] = NULL,
            [TemplateTriggerId] = NULL
        WHERE
            [HostId] = @HostId
            AND [TemplateId] = @TemplateId;

        SET @DetachedTriggers = ROWCOUNT_BIG();

        --------------------------------------------------------
        -- 3. Remove host-template association.
        --------------------------------------------------------

        DELETE FROM [templates].[HostTemplates]
        WHERE
            [HostId] = @HostId
            AND [TemplateId] = @TemplateId;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @HostId AS [HostId],
            @TemplateId AS [TemplateId],
            @DetachedItems AS [DetachedItems],
            @DetachedTriggers AS [DetachedTriggers];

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