CREATE PROCEDURE [security].[Permission_GetAll]
    @Search NVARCHAR(256) = NULL,
    @Module NVARCHAR(64) = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    SET @Search = NULLIF(TRIM(@Search), N'');
    SET @Module = NULLIF(TRIM(@Module), N'');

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
        P.[Id],
        P.[Code],
        P.[Name],
        P.[Description],
        P.[Module]
    FROM [security].[Permissions] AS P
    WHERE
        (
            @Search IS NULL
            OR P.[Code] LIKE @SearchPattern ESCAPE N'\'
            OR P.[Name] LIKE @SearchPattern ESCAPE N'\'
            OR P.[Description] LIKE @SearchPattern ESCAPE N'\'
        )
        AND
        (
            @Module IS NULL
            OR P.[Module] = @Module
        )
    ORDER BY
        P.[Module],
        P.[Code],
        P.[Id]
    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    SELECT
        COUNT_BIG(*) AS [TotalCount]
    FROM [security].[Permissions] AS P
    WHERE
        (
            @Search IS NULL
            OR P.[Code] LIKE @SearchPattern ESCAPE N'\'
            OR P.[Name] LIKE @SearchPattern ESCAPE N'\'
            OR P.[Description] LIKE @SearchPattern ESCAPE N'\'
        )
        AND
        (
            @Module IS NULL
            OR P.[Module] = @Module
        );
END;
GO