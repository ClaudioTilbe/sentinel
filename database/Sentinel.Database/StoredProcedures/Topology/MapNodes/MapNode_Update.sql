CREATE PROCEDURE [topology].[MapNode_Update]
    @NetworkMapId BIGINT,
    @Id BIGINT,
    @ExpectedMapRowVersion BINARY(8),
    @ExpectedRowVersion BINARY(8),
    @PositionX DECIMAL(12,3),
    @PositionY DECIMAL(12,3),
    @Width DECIMAL(12,3),
    @Height DECIMAL(12,3),
    @Rotation DECIMAL(6,2),
    @ZIndex INT,
    @Label NVARCHAR(256) = NULL,
    @IconKey NVARCHAR(128) = NULL,
    @AssetKey NVARCHAR(512) = NULL,
    @StyleJson NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Label = NULLIF(TRIM(@Label), N'');
    SET @IconKey = NULLIF(TRIM(@IconKey), N'');
    SET @AssetKey = NULLIF(TRIM(@AssetKey), N'');

    IF @PositionX IS NULL OR @PositionY IS NULL
        OR @PositionX < 0 OR @PositionY < 0
        THROW 59046, 'Invalid map node position.', 1;

    IF @Width IS NULL OR @Height IS NULL
        OR @Width <= 0 OR @Height <= 0
        THROW 59047, 'Invalid map node dimensions.', 1;

    IF @Rotation IS NULL
        OR @Rotation < 0 OR @Rotation >= 360
        THROW 59048, 'Invalid map node rotation.', 1;

    IF @ZIndex IS NULL OR @ZIndex < 0
        THROW 59049, 'Invalid map node Z-index.', 1;

    IF @StyleJson IS NOT NULL AND ISJSON(@StyleJson) <> 1
        THROW 59050, 'Invalid map node style JSON.', 1;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @Changed BIT = 0;
    DECLARE @MapWidth INT;
    DECLARE @MapHeight INT;
    DECLARE @MapRowVersion BINARY(8);
    DECLARE @NodeRowVersion BINARY(8);
    DECLARE @NodeType INT;
    DECLARE @IsLocked BIT;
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
            @MapWidth = [Width],
            @MapHeight = [Height],
            @MapRowVersion = [RowVersion]

        FROM [topology].[NetworkMaps]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @NetworkMapId;

        IF @MapRowVersion IS NULL
            THROW 59053, 'Parent network map does not exist.', 1;

        IF @ExpectedMapRowVersion IS NULL
            OR @ExpectedMapRowVersion <> @MapRowVersion
            THROW 59054, 'Parent network map concurrency conflict.', 1;

        --------------------------------------------------------
        -- Lock target node.
        --------------------------------------------------------

        SELECT
            @NodeRowVersion = [RowVersion],
            @NodeType = [NodeType],
            @IsLocked = [IsLocked]

        FROM [topology].[MapNodes]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE
            [Id] = @Id
            AND [NetworkMapId] = @NetworkMapId;

        IF @NodeRowVersion IS NULL
            THROW 59058, 'Map node does not exist.', 1;

        IF @ExpectedRowVersion IS NULL
            OR @ExpectedRowVersion <> @NodeRowVersion
            THROW 59059, 'Map node concurrency conflict.', 1;

        IF @IsLocked = 1
            THROW 59060, 'Map node is locked.', 1;

        --------------------------------------------------------
        -- Validate node configuration.
        --------------------------------------------------------

        IF @NodeType = 4 AND @Label IS NULL
            THROW 59052, 'Invalid map node type configuration.', 1;

        IF @NodeType = 5 AND @AssetKey IS NULL
            THROW 59052, 'Invalid map node type configuration.', 1;

        IF @PositionX + @Width > @MapWidth
            OR @PositionY + @Height > @MapHeight
            THROW 59055, 'Map node exceeds network map boundaries.', 1;

        --------------------------------------------------------
        -- Detect meaningful changes.
        --------------------------------------------------------

        IF EXISTS
        (
            SELECT
                @PositionX,
                @PositionY,
                @Width,
                @Height,
                @Rotation,
                @ZIndex,
                CONVERT(VARBINARY(MAX), @Label),
                CONVERT(VARBINARY(MAX), @IconKey),
                CONVERT(VARBINARY(MAX), @AssetKey),
                CONVERT(VARBINARY(MAX), @StyleJson)

            EXCEPT

            SELECT
                [PositionX],
                [PositionY],
                [Width],
                [Height],
                [Rotation],
                [ZIndex],
                CONVERT(VARBINARY(MAX), [Label]),
                CONVERT(VARBINARY(MAX), [IconKey]),
                CONVERT(VARBINARY(MAX), [AssetKey]),
                CONVERT(VARBINARY(MAX), [StyleJson])

            FROM [topology].[MapNodes]
            WHERE [Id] = @Id
        )
        BEGIN

            SET @NowUtc = SYSUTCDATETIME();

            UPDATE [topology].[MapNodes]

            SET
                [PositionX] = @PositionX,
                [PositionY] = @PositionY,
                [Width] = @Width,
                [Height] = @Height,
                [Rotation] = @Rotation,
                [ZIndex] = @ZIndex,
                [Label] = @Label,
                [IconKey] = @IconKey,
                [AssetKey] = @AssetKey,
                [StyleJson] = @StyleJson,

                [UpdatedAtUtc] =
                    CASE
                        WHEN @NowUtc <
                            COALESCE([UpdatedAtUtc], [CreatedAtUtc])
                        THEN COALESCE([UpdatedAtUtc], [CreatedAtUtc])
                        ELSE @NowUtc
                    END

            WHERE [Id] = @Id;

            SELECT @NodeRowVersion = [RowVersion]
            FROM [topology].[MapNodes]
            WHERE [Id] = @Id;

            EXEC [topology].[NetworkMap_Touch]
                @Id = @NetworkMapId,
                @NewRowVersion = @MapRowVersion OUTPUT;

            SET @Changed = 1;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            @Changed AS [Changed],
            @NodeRowVersion AS [RowVersion],
            @MapRowVersion AS [MapRowVersion];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO