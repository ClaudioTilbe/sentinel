CREATE PROCEDURE [templates].[HostTemplate_Apply]
    @HostId BIGINT,
    @TemplateId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Version INT;
    DECLARE @IsEnabled BIT;
    DECLARE @AppliedAtUtc DATETIME2(7);
    DECLARE @OwnTransaction BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT
            @Version = [Version],
            @IsEnabled = [IsEnabled]
        FROM [templates].[Templates]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @TemplateId;

        IF @Version IS NULL
            THROW 55007, 'Template does not exist.', 1;

        IF @IsEnabled = 0
            THROW 55042, 'Template is disabled.', 1;

        IF NOT EXISTS
        (
            SELECT 1
            FROM [monitoring].[Hosts]
                WITH (UPDLOCK, HOLDLOCK)
            WHERE [Id] = @HostId
        )
            THROW 51006, 'Host does not exist.', 1;

        IF EXISTS
        (
            SELECT 1
            FROM [templates].[HostTemplates]
                WITH (UPDLOCK, HOLDLOCK)
            WHERE
                [HostId] = @HostId
                AND [TemplateId] = @TemplateId
        )
            THROW 55049, 'Template is already applied to the host.', 1;

        SET @AppliedAtUtc = SYSUTCDATETIME();

        INSERT INTO [templates].[HostTemplates]
        (
            [HostId],
            [TemplateId],
            [AppliedVersion],
            [AppliedAtUtc],
            [LastSyncAtUtc]
        )
        VALUES
        (
            @HostId,
            @TemplateId,
            @Version,
            @AppliedAtUtc,
            NULL
        );

        EXEC [templates].[HostTemplate_Materialize]
            @HostId = @HostId,
            @TemplateId = @TemplateId;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @HostId AS [HostId],
            @TemplateId AS [TemplateId],
            @Version AS [AppliedVersion],
            @AppliedAtUtc AS [AppliedAtUtc],
            CAST(NULL AS DATETIME2(7)) AS [LastSyncAtUtc];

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