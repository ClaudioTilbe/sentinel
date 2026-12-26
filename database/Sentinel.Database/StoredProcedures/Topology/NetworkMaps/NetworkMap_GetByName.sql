CREATE PROCEDURE [topology].[NetworkMap_GetByName]
    @Name NVARCHAR(128)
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
        NM.[RowVersion]

    FROM [topology].[NetworkMaps] AS NM

    WHERE NM.[Name] = TRIM(@Name);
END;
GO