CREATE PROCEDURE [topology].[MapNode_GetByHostId]
    @HostId BIGINT,
    @NetworkMapId BIGINT = NULL,
    @IsVisible BIT = NULL,
    @IsMapEnabled BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        MN.[Id],
        MN.[NetworkMapId],
        MN.[HostId],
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

        NM.[Name] AS [NetworkMapName],
        NM.[IsEnabled] AS [NetworkMapIsEnabled],
        NM.[RowVersion] AS [MapRowVersion]

    FROM [topology].[MapNodes] AS MN

    INNER JOIN [topology].[NetworkMaps] AS NM
        ON NM.[Id] = MN.[NetworkMapId]

    WHERE
        MN.[HostId] = @HostId

        AND
        (
            @NetworkMapId IS NULL
            OR MN.[NetworkMapId] = @NetworkMapId
        )

        AND
        (
            @IsVisible IS NULL
            OR MN.[IsVisible] = @IsVisible
        )

        AND
        (
            @IsMapEnabled IS NULL
            OR NM.[IsEnabled] = @IsMapEnabled
        )

    ORDER BY
        NM.[Name],
        MN.[ZIndex],
        MN.[Id];
END;
GO