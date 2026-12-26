CREATE PROCEDURE [topology].[NetworkMap_Update]
    @Id BIGINT,
    @ExpectedRowVersion BINARY(8),
    @Name NVARCHAR(128),
    @Description NVARCHAR(1024) = NULL,
    @Width INT = 1920,
    @Height INT = 1080,
    @BackgroundColor NVARCHAR(32) = NULL,
    @BackgroundAssetKey NVARCHAR(512) = NULL,
    @GridSize INT = 20,
    @ShowGrid BIT = 1,
    @SnapToGrid BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = TRIM(@Name);

    IF @ExpectedRowVersion IS NULL
        THROW 59010, 'Expected network map row version is required.', 1;

    IF @Name IS NULL OR LEN(@Name) = 0
        THROW 59001, 'Network map name is required.', 1;

    IF @Width IS NULL OR @Width NOT BETWEEN 100 AND 100000
        THROW 59002, 'Invalid network map width.', 1;

    IF @Height IS NULL OR @Height NOT BETWEEN 100 AND 100000
        THROW 59003, 'Invalid network map height.', 1;

    IF @GridSize IS NULL OR @GridSize NOT BETWEEN 1 AND 1000
        THROW 59004, 'Invalid network map grid size.', 1;

    IF @ShowGrid IS NULL OR @SnapToGrid IS NULL
        THROW 59005, 'Network map flags are required.', 1;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @CurrentRowVersion BINARY(8);
    DECLARE @CurrentWidth INT;
    DECLARE @CurrentHeight INT;
    DECLARE @UpdatedAtUtc DATETIME2(7);
    DECLARE @Changed BIT = 0;
    DECLARE @NowUtc DATETIME2(7);

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        --------------------------------------------------------
        -- Lock parent map.
        --------------------------------------------------------

        SELECT
            @CurrentRowVersion = [RowVersion],
            @CurrentWidth = [Width],
            @CurrentHeight = [Height],
            @UpdatedAtUtc = [UpdatedAtUtc]

        FROM [topology].[NetworkMaps]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @Id;

        IF @CurrentRowVersion IS NULL
            THROW 59011, 'Network map does not exist.', 1;

        IF @CurrentRowVersion <> @ExpectedRowVersion
            THROW 59012, 'Network map concurrency conflict.', 1;

        --------------------------------------------------------
        -- Validate unique name.
        --------------------------------------------------------

        IF EXISTS
        (
            SELECT 1

            FROM [topology].[NetworkMaps]
                WITH (UPDLOCK, HOLDLOCK)

            WHERE
                [Name] = @Name
                AND [Id] <> @Id
        )
            THROW 59007, 'Network map name already exists.', 1;

        --------------------------------------------------------
        -- Validate canvas resizing.
        --------------------------------------------------------

        IF @Width < @CurrentWidth
            OR @Height < @CurrentHeight
        BEGIN

            IF EXISTS
            (
                SELECT 1

                FROM [topology].[MapNodes]

                WHERE
                    [NetworkMapId] = @Id

                    AND
                    (
                        [PositionX] + [Width] > @Width

                        OR

                        [PositionY] + [Height] > @Height
                    )
            )
                THROW 59013, 'Network map dimensions would exclude existing nodes.', 1;

        END;

        --------------------------------------------------------
        -- Detect meaningful changes.
        --------------------------------------------------------

        IF EXISTS
        (
            SELECT
                CONVERT(VARBINARY(MAX), @Name),
                CONVERT(VARBINARY(MAX), @Description),
                @Width,
                @Height,
                CONVERT(VARBINARY(MAX), @BackgroundColor),
                CONVERT(VARBINARY(MAX), @BackgroundAssetKey),
                @GridSize,
                @ShowGrid,
                @SnapToGrid

            EXCEPT

            SELECT
                CONVERT(VARBINARY(MAX), [Name]),
                CONVERT(VARBINARY(MAX), [Description]),
                [Width],
                [Height],
                CONVERT(VARBINARY(MAX), [BackgroundColor]),
                CONVERT(VARBINARY(MAX), [BackgroundAssetKey]),
                [GridSize],
                [ShowGrid],
                [SnapToGrid]

            FROM [topology].[NetworkMaps]

            WHERE [Id] = @Id
        )
        BEGIN

            SET @NowUtc = SYSUTCDATETIME();

            UPDATE [topology].[NetworkMaps]

            SET
                [Name] = @Name,
                [Description] = @Description,
                [Width] = @Width,
                [Height] = @Height,
                [BackgroundColor] = @BackgroundColor,
                [BackgroundAssetKey] = @BackgroundAssetKey,
                [GridSize] = @GridSize,
                [ShowGrid] = @ShowGrid,
                [SnapToGrid] = @SnapToGrid,

                [UpdatedAtUtc] =
                    CASE
                        WHEN @NowUtc <
                            COALESCE([UpdatedAtUtc], [CreatedAtUtc])
                        THEN COALESCE([UpdatedAtUtc], [CreatedAtUtc])
                        ELSE @NowUtc
                    END

            WHERE
                [Id] = @Id
                AND [RowVersion] = @ExpectedRowVersion;

            IF @@ROWCOUNT = 0
                THROW 59012, 'Network map concurrency conflict.', 1;

            SET @Changed = 1;

            SELECT
                @CurrentRowVersion = [RowVersion],
                @UpdatedAtUtc = [UpdatedAtUtc]

            FROM [topology].[NetworkMaps]

            WHERE [Id] = @Id;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            @Changed AS [Changed],
            @CurrentRowVersion AS [RowVersion],
            @UpdatedAtUtc AS [UpdatedAtUtc];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO