CREATE PROCEDURE [security].[Permission_GetModules]
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [Module],
        COUNT_BIG(*) AS [PermissionCount]
    FROM [security].[Permissions]
    GROUP BY
        [Module]
    ORDER BY
        [Module];
END;
GO