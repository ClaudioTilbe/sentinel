CREATE PROCEDURE [templates].[TemplateItem_Update]
    @TemplateId BIGINT,
    @Id BIGINT,
    @Name NVARCHAR(256),
    @ParametersJson NVARCHAR(MAX) = NULL,
    @Unit NVARCHAR(32) = NULL,
    @IntervalSeconds INT = 60,
    @TimeoutSeconds INT = 5,
    @HistoryRetentionDays INT = 30
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');
    SET @Unit = NULLIF(TRIM(@Unit), N'');

    IF @Name IS NULL
        THROW 55010, 'Template item name is required.', 1;

    IF @IntervalSeconds IS NULL
        OR @IntervalSeconds <= 0
        THROW 55014, 'Invalid interval.', 1;

    IF @TimeoutSeconds IS NULL
        OR @TimeoutSeconds <= 0
        THROW 55015, 'Invalid timeout.', 1;

    IF @HistoryRetentionDays IS NULL
        OR @HistoryRetentionDays <= 0
        THROW 55016, 'Invalid history retention.', 1;

    IF @ParametersJson IS NOT NULL
        AND ISJSON(@ParametersJson) <> 1
        THROW 55017, 'Invalid parameters JSON.', 1;

    DECLARE @CurrentVersion INT;
    DECLARE @NewVersion INT;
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

        IF NOT EXISTS
        (
            SELECT 1
            FROM [templates].[TemplateItems]
                WITH (UPDLOCK, HOLDLOCK)
            WHERE
                [Id] = @Id
                AND [TemplateId] = @TemplateId
        )
            THROW 55019, 'Template item does not exist.', 1;

        SET @NewVersion = @CurrentVersion;

        UPDATE TI
        SET
            [Name] = @Name,
            [ParametersJson] = @ParametersJson,
            [Unit] = @Unit,
            [IntervalSeconds] = @IntervalSeconds,
            [TimeoutSeconds] = @TimeoutSeconds,
            [HistoryRetentionDays] = @HistoryRetentionDays
        FROM [templates].[TemplateItems] AS TI
        WHERE
            TI.[Id] = @Id
            AND TI.[TemplateId] = @TemplateId
            AND EXISTS
            (
                SELECT
                    CONVERT(VARBINARY(MAX), TI.[Name]),
                    CONVERT(VARBINARY(MAX), TI.[ParametersJson]),
                    CONVERT(VARBINARY(MAX), TI.[Unit]),
                    TI.[IntervalSeconds],
                    TI.[TimeoutSeconds],
                    TI.[HistoryRetentionDays]

                EXCEPT

                SELECT
                    CONVERT(VARBINARY(MAX), @Name),
                    CONVERT(VARBINARY(MAX), @ParametersJson),
                    CONVERT(VARBINARY(MAX), @Unit),
                    @IntervalSeconds,
                    @TimeoutSeconds,
                    @HistoryRetentionDays
            );

        IF @@ROWCOUNT > 0
        BEGIN

            SET @Changed = 1;

            EXEC [templates].[Template_IncrementVersion]
                @Id = @TemplateId,
                @NewVersion = @NewVersion OUTPUT;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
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