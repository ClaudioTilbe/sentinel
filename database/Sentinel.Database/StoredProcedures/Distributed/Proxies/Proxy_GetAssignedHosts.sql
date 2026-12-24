CREATE PROCEDURE [distributed].[Proxy_GetAssignedHosts]
    @ProxyId BIGINT,
    @Search NVARCHAR(256) = NULL,
    @IsEnabled BIT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    SET @Search = NULLIF(TRIM(@Search), N'');

    IF @PageNumber IS NULL OR @PageNumber < 1
        THROW 56012, 'Invalid page number.', 1;

    IF @PageSize IS NULL
        OR @PageSize NOT BETWEEN 1 AND 500
        THROW 56013, 'Page size must be between 1 and 500.', 1;

    DECLARE @Offset BIGINT =
        (CAST(@PageNumber AS BIGINT) - 1) * @PageSize;

    DECLARE @SearchPattern NVARCHAR(1024);

    IF @Search IS NOT NULL
    BEGIN
        SET @SearchPattern =
            N'%' +
            REPLACE(
                REPLACE(
                    REPLACE(
                        REPLACE(@Search, N'\', N'\\'),
                        N'%', N'\%'
                    ),
                    N'_', N'\_'
                ),
                N'[', N'\['
            ) + N'%';
    END;

    SELECT
        H.[Id],
        H.[ProxyId],
        H.[Name],
        H.[DisplayName],
        H.[Description],
        H.[IsEnabled],
        H.[CreatedAtUtc]

    FROM [monitoring].[Hosts] AS H

    WHERE
        H.[ProxyId] = @ProxyId
        AND
        (
            @IsEnabled IS NULL
            OR H.[IsEnabled] = @IsEnabled
        )
        AND
        (
            @Search IS NULL
            OR H.[Name] LIKE @SearchPattern ESCAPE N'\'
            OR H.[DisplayName] LIKE @SearchPattern ESCAPE N'\'
        )

    ORDER BY
        H.[Name],
        H.[Id]

    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    SELECT
        COUNT_BIG(*) AS [TotalCount]

    FROM [monitoring].[Hosts] AS H

    WHERE
        H.[ProxyId] = @ProxyId
        AND
        (
            @IsEnabled IS NULL
            OR H.[IsEnabled] = @IsEnabled
        )
        AND
        (
            @Search IS NULL
            OR H.[Name] LIKE @SearchPattern ESCAPE N'\'
            OR H.[DisplayName] LIKE @SearchPattern ESCAPE N'\'
        );
END;
GO