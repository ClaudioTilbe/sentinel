CREATE PROCEDURE [templates].[TemplateItem_Create]
    @TemplateId BIGINT,
    @Name NVARCHAR(256),
    @Key NVARCHAR(256),
    @ItemType INT,
    @ValueType INT,
    @ParametersJson NVARCHAR(MAX) = NULL,
    @Unit NVARCHAR(32) = NULL,
    @IntervalSeconds INT = 60,
    @TimeoutSeconds INT = 5,
    @HistoryRetentionDays INT = 30,
    @IsEnabled BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');
    SET @Key = NULLIF(TRIM(@Key), N'');
    SET @Unit = NULLIF(TRIM(@Unit), N'');

    IF @Name IS NULL
        THROW 55010, 'Template item name is required.', 1;

    IF @Key IS NULL
        THROW 55011, 'Template item key is required.', 1;

    IF @ItemType IS NULL
        OR @ItemType NOT IN (1, 2, 3, 4, 5)
        THROW 55012, 'Invalid item type.', 1;

    IF @ValueType IS NULL
        OR @ValueType NOT IN (1, 2, 3, 4)
        THROW 55013, 'Invalid value type.', 1;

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

    IF @IsEnabled IS NULL
        THROW 55003, 'Enabled status is required.', 1;

    DECLARE @CurrentVersion INT;
    DECLARE @NewVersion INT;
    DECLARE @ItemId BIGINT;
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

        INSERT INTO [templates].[TemplateItems]
        (
            [TemplateId],
            [Name],
            [Key],
            [ItemType],
            [ValueType],
            [ParametersJson],
            [Unit],
            [IntervalSeconds],
            [TimeoutSeconds],
            [HistoryRetentionDays],
            [IsEnabled]
        )
        VALUES
        (
            @TemplateId,
            @Name,
            @Key,
            @ItemType,
            @ValueType,
            @ParametersJson,
            @Unit,
            @IntervalSeconds,
            @TimeoutSeconds,
            @HistoryRetentionDays,
            @IsEnabled
        );

        SET @ItemId = CAST(SCOPE_IDENTITY() AS BIGINT);

        EXEC [templates].[Template_IncrementVersion]
            @Id = @TemplateId,
            @NewVersion = @NewVersion OUTPUT;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @ItemId AS [Id],
            @NewVersion AS [TemplateVersion];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1
            AND XACT_STATE() <> 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 55018, 'Item key already exists in the template.', 1;

        THROW;

    END CATCH;
END;
GO