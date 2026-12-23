CREATE PROCEDURE [security].[UserRole_HasPermission]
    @UserId BIGINT,
    @PermissionCode NVARCHAR(128)
AS
BEGIN
    SET NOCOUNT ON;

    SET @PermissionCode =
        NULLIF(TRIM(@PermissionCode), N'');

    IF @PermissionCode IS NULL
        THROW 54021, 'Permission code is required.', 1;

    SELECT
        CAST
        (
            CASE
                WHEN EXISTS
                (
                    SELECT 1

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
                        AND P.[Code] = @PermissionCode
                )
                THEN 1
                ELSE 0
            END
            AS BIT
        ) AS [HasPermission];
END;
GO