CREATE PROCEDURE [topology].[MapLink_GetByNetworkInterfaceId]
    @NetworkInterfaceId BIGINT,
    @NetworkMapId BIGINT = NULL,
    @IsMapEnabled BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        ML.[Id],
        ML.[NetworkMapId],
        ML.[SourceNodeId],
        ML.[TargetNodeId],
        ML.[SourceNetworkInterfaceId],
        ML.[TargetNetworkInterfaceId],
        ML.[TriggerId],
        ML.[Label],
        ML.[LinkType],
        ML.[LineStyle],
        ML.[LineWidth],
        ML.[LineColor],
        ML.[ProblemColor],
        ML.[CapacityBps],
        ML.[StyleJson],
        ML.[IsDiscovered],
        ML.[IsVisible],
        ML.[CreatedAtUtc],
        ML.[UpdatedAtUtc],
        ML.[RowVersion],

        NM.[Name] AS [NetworkMapName],
        NM.[IsEnabled] AS [NetworkMapIsEnabled],
        NM.[RowVersion] AS [MapRowVersion],

        CASE
            WHEN ML.[SourceNetworkInterfaceId] = @NetworkInterfaceId
            THEN 1
            ELSE 2
        END AS [Direction]

    FROM [topology].[MapLinks] AS ML

    INNER JOIN [topology].[NetworkMaps] AS NM
        ON NM.[Id] = ML.[NetworkMapId]

    WHERE
        (
            ML.[SourceNetworkInterfaceId] = @NetworkInterfaceId
            OR ML.[TargetNetworkInterfaceId] = @NetworkInterfaceId
        )

        AND
        (
            @NetworkMapId IS NULL
            OR ML.[NetworkMapId] = @NetworkMapId
        )

        AND
        (
            @IsMapEnabled IS NULL
            OR NM.[IsEnabled] = @IsMapEnabled
        )

    ORDER BY
        NM.[Name],
        ML.[Id];
END;
GO