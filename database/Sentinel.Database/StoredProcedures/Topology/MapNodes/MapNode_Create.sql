CREATE PROCEDURE [topology].[MapNode_Create]
    @NetworkMapId BIGINT,
    @ExpectedMapRowVersion BINARY(8),
    @NodeType INT,
    @PositionX DECIMAL(12,3),
    @PositionY DECIMAL(12,3),
    @HostId BIGINT = NULL,
    @HostGroupId BIGINT = NULL,
    @LinkedNetworkMapId BIGINT = NULL,
    @Label NVARCHAR(256) = NULL,
    @IconKey NVARCHAR(128) = NULL,
    @AssetKey NVARCHAR(512) = NULL,
    @Width DECIMAL(12,3) = 64,
    @Height DECIMAL(12,3) = 64,
    @Rotation DECIMAL(6,2) = 0,
    @ZIndex INT = 0,
    @StyleJson NVARCHAR(MAX) = NULL,
    @IsLocked BIT = 0,
    @IsVisible BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Label = NULLIF(TRIM(@Label), N'');
    SET @IconKey = NULLIF(TRIM(@IconKey), N'');
    SET @AssetKey = NULLIF(TRIM(@AssetKey), N'');

    IF @NodeType IS NULL OR @NodeType NOT BETWEEN 1 AND 5
        THROW 59045, 'Invalid map node type.', 1;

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

    IF @IsLocked IS NULL OR @IsVisible IS NULL
        THROW 59051, 'Map node flags are required.', 1;

    IF NOT
    (
        (
            @NodeType = 1
            AND @HostId IS NOT NULL
            AND @HostGroupId IS NULL
            AND @LinkedNetworkMapId IS NULL
        )
        OR
        (
            @NodeType = 2
            AND @HostId IS NULL
            AND @HostGroupId IS NOT NULL
            AND @LinkedNetworkMapId IS NULL
        )
        OR
        (
            @NodeType = 3
            AND @HostId IS NULL
            AND @HostGroupId IS NULL
            AND @LinkedNetworkMapId IS NOT NULL
        )
        OR
        (
            @NodeType = 4
            AND @HostId IS NULL
            AND @HostGroupId IS NULL
            AND @LinkedNetworkMapId IS NULL
            AND @Label IS NOT NULL
        )
        OR
        (
            @NodeType = 5
            AND @HostId IS NULL
            AND @HostGroupId IS NULL
            AND @LinkedNetworkMapId IS NULL
            AND @AssetKey IS NOT NULL
        )
    )
        THROW 59052, 'Invalid map node type configuration.', 1;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @Id BIGINT;
    DECLARE @MapWidth INT;
    DECLARE @MapHeight INT;
    DECLARE @MapRowVersion BINARY(8);
    DECLARE @NodeRowVersion BINARY(8);
    DECLARE @NewMapRowVersion BINARY(8);

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        --------------------------------------------------------
        -- Validate hierarchy before locking parent map.
        --------------------------------------------------------

        IF @NodeType = 3
        BEGIN

            EXEC [topology].[MapNode_ValidateLinkedMap]
                @NetworkMapId = @NetworkMapId,
                @LinkedNetworkMapId = @LinkedNetworkMapId;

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
        -- Validate canvas boundaries.
        --------------------------------------------------------

        IF @PositionX + @Width > @MapWidth
            OR @PositionY + @Height > @MapHeight
            THROW 59055, 'Map node exceeds network map boundaries.', 1;

        --------------------------------------------------------
        -- Validate references.
        --------------------------------------------------------

        IF @HostId IS NOT NULL
            AND NOT EXISTS
            (
                SELECT 1
                FROM [monitoring].[Hosts] WITH (HOLDLOCK)
                WHERE [Id] = @HostId
            )
            THROW 59056, 'Map node host does not exist.', 1;

        IF @HostGroupId IS NOT NULL
            AND NOT EXISTS
            (
                SELECT 1
                FROM [monitoring].[HostGroups] WITH (HOLDLOCK)
                WHERE [Id] = @HostGroupId
            )
            THROW 59057, 'Map node host group does not exist.', 1;

        IF @LinkedNetworkMapId IS NOT NULL
            AND NOT EXISTS
            (
                SELECT 1
                FROM [topology].[NetworkMaps] WITH (HOLDLOCK)
                WHERE [Id] = @LinkedNetworkMapId
            )
            THROW 59042, 'Invalid linked network map reference.', 1;

        --------------------------------------------------------
        -- Create node.
        --------------------------------------------------------

        INSERT INTO [topology].[MapNodes]
        (
            [NetworkMapId],
            [HostId],
            [HostGroupId],
            [LinkedNetworkMapId],
            [NodeType],
            [Label],
            [IconKey],
            [AssetKey],
            [PositionX],
            [PositionY],
            [Width],
            [Height],
            [Rotation],
            [ZIndex],
            [StyleJson],
            [IsLocked],
            [IsVisible]
        )
        VALUES
        (
            @NetworkMapId,
            @HostId,
            @HostGroupId,
            @LinkedNetworkMapId,
            @NodeType,
            @Label,
            @IconKey,
            @AssetKey,
            @PositionX,
            @PositionY,
            @Width,
            @Height,
            @Rotation,
            @ZIndex,
            @StyleJson,
            @IsLocked,
            @IsVisible
        );

        SET @Id = CONVERT(BIGINT, SCOPE_IDENTITY());

        SELECT @NodeRowVersion = [RowVersion]
        FROM [topology].[MapNodes]
        WHERE [Id] = @Id;

        --------------------------------------------------------
        -- Update parent map version.
        --------------------------------------------------------

        EXEC [topology].[NetworkMap_Touch]
            @Id = @NetworkMapId,
            @NewRowVersion = @NewMapRowVersion OUTPUT;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            @NodeRowVersion AS [RowVersion],
            @NewMapRowVersion AS [MapRowVersion];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO