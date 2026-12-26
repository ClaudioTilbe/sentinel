CREATE PROCEDURE [topology].[MapNode_UpdatePosition]
    @NetworkMapId BIGINT,
    @Id BIGINT,
    @ExpectedMapRowVersion BINARY(8),
    @ExpectedRowVersion BINARY(8),
    @PositionX DECIMAL(12,3),
    @PositionY DECIMAL(12,3)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @PositionX IS NULL OR @PositionY IS NULL
        OR @PositionX < 0 OR @PositionY < 0
        THROW 59046, 'Invalid map node position.', 1;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @Changed BIT = 0;
    DECLARE @MapWidth INT;
    DECLARE @MapHeight INT;
    DECLARE @MapRowVersion BINARY(8);
    DECLARE @NodeRowVersion BINARY(8);
    DECLARE @Width DECIMAL(12,3);
    DECLARE @Height DECIMAL(12,3);
    DECLARE @CurrentX DECIMAL(12,3);
    DECLARE @CurrentY DECIMAL(12,3);
    DECLARE @IsLocked BIT;
    DECLARE @NowUtc DATETIME2(7);

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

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

        SELECT
            @NodeRowVersion = [RowVersion],
            @Width = [Width],
            @Height = [Height],
            @CurrentX = [PositionX],
            @CurrentY = [PositionY],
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

        IF @PositionX + @Width > @MapWidth
            OR @PositionY + @Height > @MapHeight
            THROW 59055, 'Map node exceeds network map boundaries.', 1;

        IF @CurrentX <> @PositionX OR @CurrentY <> @PositionY
        BEGIN

            SET @NowUtc = SYSUTCDATETIME();

            UPDATE [topology].[MapNodes]

            SET
                [PositionX] = @PositionX,
                [PositionY] = @PositionY,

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
            @PositionX AS [PositionX],
            @PositionY AS [PositionY],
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