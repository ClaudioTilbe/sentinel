CREATE PROCEDURE [topology].[MapNode_UpdateZIndex]
    @NetworkMapId BIGINT,
    @Id BIGINT,
    @ExpectedMapRowVersion BINARY(8),
    @ExpectedRowVersion BINARY(8),
    @ZIndex INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @ZIndex IS NULL OR @ZIndex < 0
        THROW 59049, 'Invalid map node Z-index.', 1;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @Changed BIT = 0;
    DECLARE @MapRowVersion BINARY(8);
    DECLARE @NodeRowVersion BINARY(8);
    DECLARE @CurrentZIndex INT;
    DECLARE @IsLocked BIT;
    DECLARE @NowUtc DATETIME2(7);

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT @MapRowVersion = [RowVersion]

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
            @CurrentZIndex = [ZIndex],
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

        IF @CurrentZIndex <> @ZIndex
        BEGIN

            SET @NowUtc = SYSUTCDATETIME();

            UPDATE [topology].[MapNodes]

            SET
                [ZIndex] = @ZIndex,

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
            @ZIndex AS [ZIndex],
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