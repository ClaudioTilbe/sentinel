CREATE PROCEDURE [security].[UserRole_GetEffectivePermissions]
    @UserId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT DISTINCT
        P.[Id],
        P.[Code],
        P.[Name],
        P.[Description],
        P.[Module]

    FROM [security].[Users] AS U

    INNER JOIN [security].[UserRoles] AS UR
        ON UR.[UserId] = U.[Id]

    INNER JOIN [security].[Roles] AS R
        ON R.[Id] = UR.[RoleId]

    INNER JOIN [security].[RolePermissions] AS RP
        ON RP.[RoleId] = R.[Id]

    INNER JOIN [security].[Permissions] AS P
        ON P.[Id] = RP.[PermissionId]

    WHERE
        U.[Id] = @UserId
        AND U.[IsEnabled] = 1
        AND R.[IsEnabled] = 1

    ORDER BY
        P.[Module],
        P.[Code];
END;
GO