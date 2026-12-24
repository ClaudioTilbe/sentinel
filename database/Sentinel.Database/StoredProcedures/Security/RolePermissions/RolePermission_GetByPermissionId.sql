CREATE PROCEDURE [security].[RolePermission_GetByPermissionId]
    @PermissionId BIGINT,
    @IsSystem BIT = NULL,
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
        RP.[PermissionId],
        RP.[RoleId],
        R.[Name],
        R.[Description],
        R.[IsSystem],
        R.[IsEnabled],
        R.[CreatedAtUtc]

    FROM [security].[RolePermissions] AS RP

    INNER JOIN [security].[Roles] AS R
        ON R.[Id] = RP.[RoleId]

    WHERE
        RP.[PermissionId] = @PermissionId
        AND
        (
            @IsSystem IS NULL
            OR R.[IsSystem] = @IsSystem
        )
        AND
        (
            @IsEnabled IS NULL
            OR R.[IsEnabled] = @IsEnabled
        )

    ORDER BY
        R.[Name],
        R.[Id]

    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    SELECT
        COUNT_BIG(*) AS [TotalCount]

    FROM [security].[RolePermissions] AS RP

    INNER JOIN [security].[Roles] AS R
        ON R.[Id] = RP.[RoleId]

    WHERE
        RP.[PermissionId] = @PermissionId
        AND
        (
            @IsSystem IS NULL
            OR R.[IsSystem] = @IsSystem
        )
        AND
        (
            @IsEnabled IS NULL
            OR R.[IsEnabled] = @IsEnabled
        );
END;
GO