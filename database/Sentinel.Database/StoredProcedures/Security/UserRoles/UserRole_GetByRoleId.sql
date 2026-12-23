CREATE PROCEDURE [security].[UserRole_GetByRoleId]
    @RoleId BIGINT,
    @IsEnabled BIT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    IF @PageNumber IS NULL OR @PageNumber < 1
        THROW 54007, 'Invalid page number.', 1;

    IF @PageSize IS NULL
        OR @PageSize NOT BETWEEN 1 AND 500
        THROW 54008, 'Page size must be between 1 and 500.', 1;

    DECLARE @Offset BIGINT =
        (CAST(@PageNumber AS BIGINT) - 1) * @PageSize;

    SELECT
        UR.[RoleId],
        UR.[UserId],
        U.[Username],
        U.[Email],
        U.[DisplayName],
        U.[IsEnabled],
        UR.[AssignedAtUtc]
    FROM [security].[UserRoles] AS UR

    INNER JOIN [security].[Users] AS U
        ON U.[Id] = UR.[UserId]

    WHERE
        UR.[RoleId] = @RoleId
        AND
        (
            @IsEnabled IS NULL
            OR U.[IsEnabled] = @IsEnabled
        )

    ORDER BY
        U.[Username],
        U.[Id]

    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    SELECT
        COUNT_BIG(*) AS [TotalCount]
    FROM [security].[UserRoles] AS UR

    INNER JOIN [security].[Users] AS U
        ON U.[Id] = UR.[UserId]

    WHERE
        UR.[RoleId] = @RoleId
        AND
        (
            @IsEnabled IS NULL
            OR U.[IsEnabled] = @IsEnabled
        );
END;
GO