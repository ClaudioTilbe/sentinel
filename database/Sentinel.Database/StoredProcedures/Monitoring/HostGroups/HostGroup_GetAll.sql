CREATE PROCEDURE [monitoring].[HostGroup_GetAll]
    @Search NVARCHAR(128) = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    IF @PageNumber IS NULL OR @PageNumber < 1
        THROW 51004, 'Page number must be greater than zero.', 1;

    IF @PageSize IS NULL OR @PageSize NOT BETWEEN 1 AND 500
        THROW 51005, 'Page size must be between 1 and 500.', 1;

    SET @Search = NULLIF(TRIM(@Search), N'');

    DECLARE @SearchPattern NVARCHAR(512);

    IF @Search IS NOT NULL
    BEGIN
        SET @SearchPattern = N'%' +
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

    DECLARE @Offset BIGINT =
        (CONVERT(BIGINT, @PageNumber) - 1) * @PageSize;

    ;WITH [PagedGroups] AS
    (
        SELECT
            [HG].[Id],
            [HG].[Name],
            [HG].[Description]
        FROM [monitoring].[HostGroups] AS [HG]
        WHERE
        (
            @Search IS NULL
            OR [HG].[Name] LIKE @SearchPattern ESCAPE N'\'
        )
        ORDER BY
            [HG].[Name],
            [HG].[Id]
        OFFSET @Offset ROWS
        FETCH NEXT @PageSize ROWS ONLY
    )
    SELECT
        [PG].[Id],
        [PG].[Name],
        [PG].[Description],
        (
            SELECT COUNT_BIG(*)
            FROM [monitoring].[HostGroupMembers] AS [HGM]
            WHERE [HGM].[HostGroupId] = [PG].[Id]
        ) AS [HostCount]
    FROM [PagedGroups] AS [PG]
    ORDER BY
        [PG].[Name],
        [PG].[Id];

    SELECT
        COUNT_BIG(*) AS [TotalCount]
    FROM [monitoring].[HostGroups] AS [HG]
    WHERE
    (
        @Search IS NULL
        OR [HG].[Name] LIKE @SearchPattern ESCAPE N'\'
    );
END;
GO