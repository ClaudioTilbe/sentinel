CREATE PROCEDURE [topology].[MapNode_GetById]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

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

        NM.[Name] AS [NetworkMapName],
        NM.[RowVersion] AS [MapRowVersion],

        H.[Name] AS [HostName],
        H.[DisplayName] AS [HostDisplayName],
        H.[IsEnabled] AS [HostIsEnabled],

        HG.[Name] AS [HostGroupName],

        LM.[Name] AS [LinkedNetworkMapName],
        LM.[IsEnabled] AS [LinkedNetworkMapIsEnabled]

    FROM [topology].[MapNodes] AS MN

    INNER JOIN [topology].[NetworkMaps] AS NM
        ON NM.[Id] = MN.[NetworkMapId]

    LEFT JOIN [monitoring].[Hosts] AS H
        ON H.[Id] = MN.[HostId]

    LEFT JOIN [monitoring].[HostGroups] AS HG
        ON HG.[Id] = MN.[HostGroupId]

    LEFT JOIN [topology].[NetworkMaps] AS LM
        ON LM.[Id] = MN.[LinkedNetworkMapId]

    WHERE MN.[Id] = @Id;
END;
GO