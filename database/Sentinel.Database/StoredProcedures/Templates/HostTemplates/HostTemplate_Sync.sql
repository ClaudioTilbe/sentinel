CREATE PROCEDURE [templates].[HostTemplate_Sync]
    @HostId BIGINT,
    @TemplateId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @CurrentVersion INT;
    DECLARE @AppliedVersion INT;
    DECLARE @IsEnabled BIT;
    DECLARE @AppliedAtUtc DATETIME2(7);
    DECLARE @LastSyncAtUtc DATETIME2(7);
    DECLARE @Changed BIT = 0;
    DECLARE @OwnTransaction BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT
            @CurrentVersion = [Version],
            @IsEnabled = [IsEnabled]
        FROM [templates].[Templates]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @TemplateId;

        IF @CurrentVersion IS NULL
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

        SELECT
            @AppliedVersion = [AppliedVersion],
            @AppliedAtUtc = [AppliedAtUtc],
            @LastSyncAtUtc = [LastSyncAtUtc]
        FROM [templates].[HostTemplates]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE
            [HostId] = @HostId
            AND [TemplateId] = @TemplateId;

        IF @AppliedVersion IS NULL
            THROW 55043, 'Host template association does not exist.', 1;

        IF @AppliedVersion > @CurrentVersion
            THROW 55050, 'Applied version is greater than the current template version.', 1;

        IF @AppliedVersion < @CurrentVersion
        BEGIN

            EXEC [templates].[HostTemplate_Materialize]
                @HostId = @HostId,
                @TemplateId = @TemplateId;

            DECLARE @NowUtc DATETIME2(7) =
                SYSUTCDATETIME();

            SET @LastSyncAtUtc =
                CASE
                    WHEN @NowUtc < @AppliedAtUtc
                        THEN @AppliedAtUtc
                    WHEN @LastSyncAtUtc > @NowUtc
                        THEN @LastSyncAtUtc
                    ELSE @NowUtc
                END;

            UPDATE [templates].[HostTemplates]
            SET
                [AppliedVersion] = @CurrentVersion,
                [LastSyncAtUtc] = @LastSyncAtUtc
            WHERE
                [HostId] = @HostId
                AND [TemplateId] = @TemplateId;

            SET @Changed = 1;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @HostId AS [HostId],
            @TemplateId AS [TemplateId],
            @AppliedVersion AS [PreviousVersion],
            @CurrentVersion AS [AppliedVersion],
            @LastSyncAtUtc AS [LastSyncAtUtc],
            @Changed AS [Changed];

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