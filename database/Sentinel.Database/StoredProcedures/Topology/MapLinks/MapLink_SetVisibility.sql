CREATE PROCEDURE [topology].[MapLink_SetVisibility]
    @NetworkMapId BIGINT,
    @Id BIGINT,
    @ExpectedMapRowVersion BINARY(8),
    @ExpectedRowVersion BINARY(8),
    @IsVisible BIT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @IsVisible IS NULL
        THROW 59077, 'Map link flags are required.', 1;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @Changed BIT = 0;
    DECLARE @MapRowVersion BINARY(8);
    DECLARE @LinkRowVersion BINARY(8);
    DECLARE @CurrentIsVisible BIT;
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
            @LinkRowVersion = [RowVersion],
            @CurrentIsVisible = [IsVisible]

        FROM [topology].[MapLinks]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE
            [Id] = @Id
            AND [NetworkMapId] = @NetworkMapId;

        IF @LinkRowVersion IS NULL
            THROW 59078, 'Map link does not exist.', 1;

        IF @ExpectedRowVersion IS NULL
            OR @ExpectedRowVersion <> @LinkRowVersion
            THROW 59079, 'Map link concurrency conflict.', 1;

        IF @CurrentIsVisible <> @IsVisible
        BEGIN

            SET @NowUtc = SYSUTCDATETIME();

            UPDATE [topology].[MapLinks]

            SET
                [IsVisible] = @IsVisible,

                [UpdatedAtUtc] =
                    CASE
                        WHEN @NowUtc <
                            COALESCE([UpdatedAtUtc], [CreatedAtUtc])
                        THEN COALESCE([UpdatedAtUtc], [CreatedAtUtc])
                        ELSE @NowUtc
                    END

            WHERE [Id] = @Id;

            SELECT @LinkRowVersion = [RowVersion]
            FROM [topology].[MapLinks]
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
            @IsVisible AS [IsVisible],
            @LinkRowVersion AS [RowVersion],
            @MapRowVersion AS [MapRowVersion];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO