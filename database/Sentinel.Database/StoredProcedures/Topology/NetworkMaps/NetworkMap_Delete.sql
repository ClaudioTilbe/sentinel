CREATE PROCEDURE [topology].[NetworkMap_Delete]
    @Id BIGINT,
    @ExpectedRowVersion BINARY(8)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @ExpectedRowVersion IS NULL
        THROW 59010, 'Expected network map row version is required.', 1;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @CurrentRowVersion BINARY(8);
    DECLARE @IsEnabled BIT;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        --------------------------------------------------------
        -- Lock parent network map.
        --------------------------------------------------------

        SELECT
            @CurrentRowVersion = [RowVersion],
            @IsEnabled = [IsEnabled]

        FROM [topology].[NetworkMaps]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @Id;

        IF @CurrentRowVersion IS NULL
            THROW 59011, 'Network map does not exist.', 1;

        IF @CurrentRowVersion <> @ExpectedRowVersion
            THROW 59012, 'Network map concurrency conflict.', 1;

        IF @IsEnabled = 1
            THROW 59015, 'Network map must be disabled before deletion.', 1;

        --------------------------------------------------------
        -- Validate dependent links.
        --------------------------------------------------------

        IF EXISTS
        (
            SELECT 1

            FROM [topology].[MapLinks]

            WHERE [NetworkMapId] = @Id
        )
            THROW 59016, 'Network map contains links.', 1;

        --------------------------------------------------------
        -- Validate dependent nodes.
        --------------------------------------------------------

        IF EXISTS
        (
            SELECT 1

            FROM [topology].[MapNodes]

            WHERE [NetworkMapId] = @Id
        )
            THROW 59017, 'Network map contains nodes.', 1;

        --------------------------------------------------------
        -- Validate incoming map references.
        --------------------------------------------------------

        IF EXISTS
        (
            SELECT 1

            FROM [topology].[MapNodes]

            WHERE [LinkedNetworkMapId] = @Id
        )
            THROW 59018, 'Network map is referenced by another map.', 1;

        --------------------------------------------------------
        -- Delete network map.
        --------------------------------------------------------

        DELETE FROM [topology].[NetworkMaps]

        WHERE
            [Id] = @Id
            AND [RowVersion] = @ExpectedRowVersion;

        IF @@ROWCOUNT = 0
            THROW 59012, 'Network map concurrency conflict.', 1;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            CAST(1 AS BIT) AS [Deleted];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        IF ERROR_NUMBER() = 547
            THROW 59019, 'Network map has dependent records.', 1;

        THROW;

    END CATCH;
END;
GO