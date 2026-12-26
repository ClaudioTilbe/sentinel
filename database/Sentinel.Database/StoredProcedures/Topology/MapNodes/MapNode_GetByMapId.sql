CREATE PROCEDURE [topology].[MapNode_GetByMapId]
    @NetworkMapId BIGINT,
    @NodeType INT = NULL,
    @IsVisible BIT = NULL,
    @IsLocked BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @NodeType IS NOT NULL
        AND @NodeType NOT BETWEEN 1 AND 5
        THROW 59045, 'Invalid map node type.', 1;

    SELECT
        MN.[Id],
        MN.[NetworkMapId],
        MN.[HostId],
        MN.[HostGroupId],
        MN.[LinkedNetworkMapId],
        MN.[NodeType],
        MN.[Label],
        MN.[IconKey],
        MN.[AssetKey],
        MN.[PositionX],
        MN.[PositionY],
        MN.[Width],
        MN.[Height],
        MN.[Rotation],
        MN.[ZIndex],
        MN.[StyleJson],
        MN.[IsLocked],
        MN.[IsVisible],
        MN.[CreatedAtUtc],
        MN.[UpdatedAtUtc],
        MN.[RowVersion],

        H.[Name] AS [HostName],
        H.[DisplayName] AS [HostDisplayName],
        H.[IsEnabled] AS [HostIsEnabled],

        HG.[Name] AS [HostGroupName],

        LM.[Name] AS [LinkedNetworkMapName],
        LM.[IsEnabled] AS [LinkedNetworkMapIsEnabled]

    FROM [topology].[MapNodes] AS MN

    LEFT JOIN [monitoring].[Hosts] AS H
        ON H.[Id] = MN.[HostId]

    LEFT JOIN [monitoring].[HostGroups] AS HG
        ON HG.[Id] = MN.[HostGroupId]

    LEFT JOIN [topology].[NetworkMaps] AS LM
        ON LM.[Id] = MN.[LinkedNetworkMapId]

    WHERE
        MN.[NetworkMapId] = @NetworkMapId

        AND
        (
            @NodeType IS NULL
            OR MN.[NodeType] = @NodeType
        )

        AND
        (
            @IsVisible IS NULL
            OR MN.[IsVisible] = @IsVisible
        )

        AND
        (
            @IsLocked IS NULL
            OR MN.[IsLocked] = @IsLocked
        )

    ORDER BY
        MN.[ZIndex],
        MN.[Id];
END;
GO