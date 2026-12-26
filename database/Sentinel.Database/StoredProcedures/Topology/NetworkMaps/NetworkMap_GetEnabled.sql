CREATE PROCEDURE [topology].[NetworkMap_GetEnabled]
    @ExcludeId BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [Id],
        [Name],
        [Description],
        [Width],
        [Height],
        [BackgroundColor],
        [BackgroundAssetKey],
        [RowVersion]

    FROM [topology].[NetworkMaps]

    WHERE
        [IsEnabled] = 1

        AND
        (
            @ExcludeId IS NULL
            OR [Id] <> @ExcludeId
        )

    ORDER BY
        [Name],
        [Id];
END;
GO