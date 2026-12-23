CREATE PROCEDURE [security].[UserRole_GetByUserId]
    @UserId BIGINT,
    @IsEnabled BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        UR.[UserId],
        UR.[RoleId],
        R.[Name],
        R.[Description],
        R.[IsSystem],
        R.[IsEnabled],
        UR.[AssignedAtUtc]
    FROM [security].[UserRoles] AS UR

    INNER JOIN [security].[Roles] AS R
        ON R.[Id] = UR.[RoleId]

    WHERE
        UR.[UserId] = @UserId
        AND
        (
            @IsEnabled IS NULL
            OR R.[IsEnabled] = @IsEnabled
        )

    ORDER BY
        R.[Name],
        R.[Id];
END;
GO