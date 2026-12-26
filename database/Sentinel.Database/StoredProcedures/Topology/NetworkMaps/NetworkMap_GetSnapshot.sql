CREATE PROCEDURE [topology].[NetworkMap_GetSnapshot]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @MapRowVersion BINARY(8);

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        --------------------------------------------------------
        -- Lock map configuration for consistent reading.
        --------------------------------------------------------

        SELECT @MapRowVersion = [RowVersion]

        FROM [topology].[NetworkMaps]
            WITH (HOLDLOCK)

        WHERE [Id] = @Id;

        IF @MapRowVersion IS NULL
            THROW 59053, 'Parent network map does not exist.', 1;

        --------------------------------------------------------
        -- Result set 1: Network map.
        --------------------------------------------------------

        SELECT
            [Id],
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
            [IsEnabled],
            [CreatedAtUtc],
            [UpdatedAtUtc],
            [RowVersion]

        FROM [topology].[NetworkMaps]

        WHERE [Id] = @Id;

        --------------------------------------------------------
        -- Result set 2: Map nodes.
        --------------------------------------------------------

        EXEC [topology].[MapNode_GetByMapId]
            @NetworkMapId = @Id;

        --------------------------------------------------------
        -- Result set 3: Map links.
        --------------------------------------------------------

        EXEC [topology].[MapLink_GetByMapId]
            @NetworkMapId = @Id;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO