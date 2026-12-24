CREATE PROCEDURE [security].[RolePermission_Exists]
    @RoleId BIGINT,
    @PermissionId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        CAST
        (
            CASE
                WHEN EXISTS
                (
                    SELECT 1
                    FROM [security].[RolePermissions]
                    WHERE
                        [RoleId] = @RoleId
                        AND [PermissionId] = @PermissionId
                )
                THEN 1
                ELSE 0
            END
            AS BIT
        ) AS [Exists];
END;
GO