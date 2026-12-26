CREATE PROCEDURE [topology].[MapNode_Delete]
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
    DECLARE @NodeRowVersion BINARY(8);
    DECLARE @IsLocked BIT;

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
        -- Lock target node.
        --------------------------------------------------------

        SELECT
            @NodeRowVersion = [RowVersion],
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
        -- Validate outgoing links.
        --------------------------------------------------------

        IF EXISTS
        (
            SELECT 1
            FROM [topology].[MapLinks]
            WHERE
                [NetworkMapId] = @NetworkMapId
                AND [SourceNodeId] = @Id
        )
            THROW 59061, 'Map node has associated links.', 1;

        --------------------------------------------------------
        -- Validate incoming links.
        --------------------------------------------------------

        IF EXISTS
        (
            SELECT 1
            FROM [topology].[MapLinks]
            WHERE
                [NetworkMapId] = @NetworkMapId
                AND [TargetNodeId] = @Id
        )
            THROW 59061, 'Map node has associated links.', 1;

        --------------------------------------------------------
        -- Delete node.
        --------------------------------------------------------

        DELETE FROM [topology].[MapNodes]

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
            THROW 59062, 'Map node has dependent records.', 1;

        THROW;

    END CATCH;
END;
GO