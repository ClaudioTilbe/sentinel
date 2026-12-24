CREATE PROCEDURE [security].[RolePermission_GetByRoleId]
    @RoleId BIGINT,
    @Module NVARCHAR(64) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SET @Module = NULLIF(TRIM(@Module), N'');

    SELECT
        RP.[RoleId],
        RP.[PermissionId],
        P.[Code],
        P.[Name],
        P.[Description],
        P.[Module]

    FROM [security].[RolePermissions] AS RP

    INNER JOIN [security].[Permissions] AS P
        ON P.[Id] = RP.[PermissionId]

    WHERE
        RP.[RoleId] = @RoleId
        AND
        (
            @Module IS NULL
            OR P.[Module] = @Module
        )

    ORDER BY
        P.[Module],
        P.[Code];
END;
GO