CREATE PROCEDURE [topology].[NetworkMap_GetById]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        NM.[Id],
        NM.[CreatedByUserId],
        NM.[Name],
        NM.[Description],
        NM.[Width],
        NM.[Height],
        NM.[BackgroundColor],
        NM.[BackgroundAssetKey],
        NM.[GridSize],
        NM.[ShowGrid],
        NM.[SnapToGrid],
        NM.[IsEnabled],
        NM.[CreatedAtUtc],
        NM.[UpdatedAtUtc],
        NM.[RowVersion],

        U.[Username] AS [CreatedByUsername],
        U.[DisplayName] AS [CreatedByDisplayName],

        (
            SELECT COUNT_BIG(*)

            FROM [topology].[MapNodes] AS MN

            WHERE MN.[NetworkMapId] = NM.[Id]

        ) AS [NodeCount],

        (
            SELECT COUNT_BIG(*)

            FROM [topology].[MapLinks] AS ML

            WHERE ML.[NetworkMapId] = NM.[Id]

        ) AS [LinkCount]

    FROM [topology].[NetworkMaps] AS NM

    LEFT JOIN [security].[Users] AS U
        ON U.[Id] = NM.[CreatedByUserId]

    WHERE NM.[Id] = @Id;
END;
GO