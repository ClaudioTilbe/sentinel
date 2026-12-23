CREATE PROCEDURE [security].[Role_GetAll]
    @Search NVARCHAR(256) = NULL,
    @IsSystem BIT = NULL,
    @IsEnabled BIT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    SET @Search = NULLIF(TRIM(@Search), N'');

    IF @PageNumber IS NULL OR @PageNumber < 1
        THROW 54007, 'Invalid page number.', 1;

    IF @PageSize IS NULL
        OR @PageSize NOT BETWEEN 1 AND 500
        THROW 54008, 'Page size must be between 1 and 500.', 1;

    DECLARE @Offset BIGINT =
        (CAST(@PageNumber AS BIGINT) - 1) * @PageSize;

    DECLARE @SearchPattern NVARCHAR(1024);

    IF @Search IS NOT NULL
    BEGIN

        SET @SearchPattern =
            REPLACE(
                REPLACE(
                    REPLACE(
                        REPLACE(@Search, N'\', N'\\'),
                        N'%', N'\%'
                    ),
                    N'_', N'\_'
                ),
                N'[', N'\['
            );

        SET @SearchPattern =
            N'%' + @SearchPattern + N'%';

    END;

    SELECT
        R.[Id],
        R.[Name],
        R.[Description],
        R.[IsSystem],
        R.[IsEnabled],
        R.[CreatedAtUtc]
    FROM [security].[Roles] AS R
    WHERE
        (
            @Search IS NULL
            OR R.[Name] LIKE @SearchPattern ESCAPE N'\'
            OR R.[Description] LIKE @SearchPattern ESCAPE N'\'
        )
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
    FROM [security].[Roles] AS R
    WHERE
        (
            @Search IS NULL
            OR R.[Name] LIKE @SearchPattern ESCAPE N'\'
            OR R.[Description] LIKE @SearchPattern ESCAPE N'\'
        )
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