CREATE PROCEDURE [topology].[MapLink_GetByNodeId]
    @NetworkMapId BIGINT,
    @NodeId BIGINT,
    @IsVisible BIT = NULL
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

        CASE
            WHEN ML.[SourceNodeId] = @NodeId
            THEN ML.[TargetNodeId]
            ELSE ML.[SourceNodeId]
        END AS [ConnectedNodeId],

        CASE
            WHEN ML.[SourceNodeId] = @NodeId
            THEN 1
            ELSE 2
        END AS [Direction]

    FROM [topology].[MapLinks] AS ML

    WHERE
        ML.[NetworkMapId] = @NetworkMapId

        AND
        (
            ML.[SourceNodeId] = @NodeId
            OR ML.[TargetNodeId] = @NodeId
        )

        AND
        (
            @IsVisible IS NULL
            OR ML.[IsVisible] = @IsVisible
        )

    ORDER BY ML.[Id];
END;
GO