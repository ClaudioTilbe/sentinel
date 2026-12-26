CREATE PROCEDURE [topology].[MapNode_ValidateLinkedMap]
    @NetworkMapId BIGINT,
    @LinkedNetworkMapId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF XACT_STATE() <> 1
        THROW 59041, 'Linked map validation requires an active transaction.', 1;

    IF @NetworkMapId IS NULL
        OR @LinkedNetworkMapId IS NULL
        THROW 59042, 'Invalid linked network map reference.', 1;

    IF @NetworkMapId = @LinkedNetworkMapId
        THROW 59043, 'Circular network map reference detected.', 1;

    DECLARE @LockResult INT;

    EXEC @LockResult = sys.sp_getapplock
        @Resource = N'Sentinel.Topology.MapHierarchy',
        @LockMode = N'Exclusive',
        @LockOwner = N'Transaction',
        @LockTimeout = 10000;

    IF @LockResult < 0
        THROW 59044, 'Unable to acquire network map hierarchy lock.', 1;

    IF NOT EXISTS
    (
        SELECT 1
        FROM [topology].[NetworkMaps]
        WHERE [Id] = @NetworkMapId
    )
        THROW 59042, 'Invalid linked network map reference.', 1;

    IF NOT EXISTS
    (
        SELECT 1
        FROM [topology].[NetworkMaps]
        WHERE [Id] = @LinkedNetworkMapId
    )
        THROW 59042, 'Invalid linked network map reference.', 1;

    DECLARE @Visited TABLE
    (
        [NetworkMapId] BIGINT PRIMARY KEY,
        [Processed] BIT NOT NULL DEFAULT (0)
    );

    DECLARE @CurrentMapId BIGINT;

    INSERT INTO @Visited ([NetworkMapId])
    VALUES (@LinkedNetworkMapId);

    WHILE EXISTS
    (
        SELECT 1
        FROM @Visited
        WHERE [Processed] = 0
    )
    BEGIN

        SELECT TOP (1)
            @CurrentMapId = [NetworkMapId]
        FROM @Visited
        WHERE [Processed] = 0
        ORDER BY [NetworkMapId];

        IF @CurrentMapId = @NetworkMapId
            THROW 59043, 'Circular network map reference detected.', 1;

        INSERT INTO @Visited ([NetworkMapId])

        SELECT DISTINCT MN.[LinkedNetworkMapId]

        FROM [topology].[MapNodes] AS MN
            WITH (READCOMMITTEDLOCK)

        WHERE
            MN.[NetworkMapId] = @CurrentMapId
            AND MN.[NodeType] = 3
            AND MN.[LinkedNetworkMapId] IS NOT NULL

            AND NOT EXISTS
            (
                SELECT 1
                FROM @Visited AS V
                WHERE V.[NetworkMapId] =
                    MN.[LinkedNetworkMapId]
            );

        UPDATE @Visited
        SET [Processed] = 1
        WHERE [NetworkMapId] = @CurrentMapId;

    END;
END;
GO