CREATE PROCEDURE [topology].[MapLink_Delete]
    @NetworkMapId BIGINT,
    @Id BIGINT,
    @ExpectedMapRowVersion BINARY(8),
    @ExpectedRowVersion BINARY(8)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @MapRowVersion BINARY(8);
    DECLARE @LinkRowVersion BINARY(8);

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        --------------------------------------------------------
        -- Lock parent map.
        --------------------------------------------------------

        SELECT @MapRowVersion = [RowVersion]

        FROM [topology].[NetworkMaps]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @NetworkMapId;

        IF @MapRowVersion IS NULL
            THROW 59053, 'Parent network map does not exist.', 1;

        IF @ExpectedMapRowVersion IS NULL
            OR @ExpectedMapRowVersion <> @MapRowVersion
            THROW 59054, 'Parent network map concurrency conflict.', 1;

        --------------------------------------------------------
        -- Lock target link.
        --------------------------------------------------------

        SELECT @LinkRowVersion = [RowVersion]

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

        --------------------------------------------------------
        -- Delete link.
        --------------------------------------------------------

        DELETE FROM [topology].[MapLinks]

        WHERE
            [Id] = @Id
            AND [NetworkMapId] = @NetworkMapId;

        EXEC [topology].[NetworkMap_Touch]
            @Id = @NetworkMapId,
            @NewRowVersion = @MapRowVersion OUTPUT;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            CAST(1 AS BIT) AS [Deleted],
            @MapRowVersion AS [MapRowVersion];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        IF ERROR_NUMBER() = 547
            THROW 59080, 'Map link has dependent records.', 1;

        THROW;

    END CATCH;
END;
GO