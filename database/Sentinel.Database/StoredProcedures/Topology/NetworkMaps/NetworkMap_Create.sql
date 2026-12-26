CREATE PROCEDURE [topology].[NetworkMap_Create]
    @Name NVARCHAR(128),
    @Description NVARCHAR(1024) = NULL,
    @CreatedByUserId BIGINT = NULL,
    @Width INT = 1920,
    @Height INT = 1080,
    @BackgroundColor NVARCHAR(32) = NULL,
    @BackgroundAssetKey NVARCHAR(512) = NULL,
    @GridSize INT = 20,
    @ShowGrid BIT = 1,
    @SnapToGrid BIT = 1,
    @IsEnabled BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = TRIM(@Name);

    IF @Name IS NULL OR LEN(@Name) = 0
        THROW 59001, 'Network map name is required.', 1;

    IF @Width IS NULL OR @Width NOT BETWEEN 100 AND 100000
        THROW 59002, 'Invalid network map width.', 1;

    IF @Height IS NULL OR @Height NOT BETWEEN 100 AND 100000
        THROW 59003, 'Invalid network map height.', 1;

    IF @GridSize IS NULL OR @GridSize NOT BETWEEN 1 AND 1000
        THROW 59004, 'Invalid network map grid size.', 1;

    IF @ShowGrid IS NULL
        OR @SnapToGrid IS NULL
        OR @IsEnabled IS NULL
        THROW 59005, 'Network map flags are required.', 1;

    DECLARE @OwnTransaction BIT = 0;

    DECLARE @Created TABLE
    (
        [Id] BIGINT,
        [RowVersion] BINARY(8),
        [CreatedAtUtc] DATETIME2(7)
    );

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        IF @CreatedByUserId IS NOT NULL
            AND NOT EXISTS
            (
                SELECT 1

                FROM [security].[Users] WITH (HOLDLOCK)

                WHERE
                    [Id] = @CreatedByUserId
                    AND [IsEnabled] = 1
            )
            THROW 59006, 'Network map creator is unavailable.', 1;

        IF EXISTS
        (
            SELECT 1

            FROM [topology].[NetworkMaps]
                WITH (UPDLOCK, HOLDLOCK)

            WHERE [Name] = @Name
        )
            THROW 59007, 'Network map name already exists.', 1;

        INSERT INTO [topology].[NetworkMaps]
        (
            [CreatedByUserId],
            [Name],
            [Description],
            [Width],
            [Height],
            [BackgroundColor],
            [BackgroundAssetKey],
            [GridSize],
            [ShowGrid],
            [SnapToGrid],
            [IsEnabled]
        )

        OUTPUT
            INSERTED.[Id],
            INSERTED.[RowVersion],
            INSERTED.[CreatedAtUtc]

        INTO @Created

        VALUES
        (
            @CreatedByUserId,
            @Name,
            @Description,
            @Width,
            @Height,
            @BackgroundColor,
            @BackgroundAssetKey,
            @GridSize,
            @ShowGrid,
            @SnapToGrid,
            @IsEnabled
        );

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            [Id],
            [RowVersion],
            [CreatedAtUtc]

        FROM @Created;

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO