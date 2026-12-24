CREATE PROCEDURE [templates].[Template_GetAll]
    @Search NVARCHAR(256) = NULL,
    @IsEnabled BIT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    SET @Search = NULLIF(TRIM(@Search), N'');

    IF @PageNumber IS NULL OR @PageNumber < 1
        THROW 55005, 'Invalid page number.', 1;

    IF @PageSize IS NULL
        OR @PageSize NOT BETWEEN 1 AND 500
        THROW 55006, 'Page size must be between 1 and 500.', 1;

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

    ;WITH [PagedTemplates] AS
    (
        SELECT
            T.[Id],
            T.[Name],
            T.[DisplayName],
            T.[Description],
            T.[Version],
            T.[IsEnabled],
            T.[CreatedAtUtc],
            T.[UpdatedAtUtc]
        FROM [templates].[Templates] AS T
        WHERE
            (
                @Search IS NULL
                OR T.[Name] LIKE @SearchPattern ESCAPE N'\'
                OR T.[DisplayName] LIKE @SearchPattern ESCAPE N'\'
                OR T.[Description] LIKE @SearchPattern ESCAPE N'\'
            )
            AND
            (
                @IsEnabled IS NULL
                OR T.[IsEnabled] = @IsEnabled
            )
        ORDER BY
            T.[Name],
            T.[Id]
        OFFSET @Offset ROWS
        FETCH NEXT @PageSize ROWS ONLY
    )

    SELECT
        T.[Id],
        T.[Name],
        T.[DisplayName],
        T.[Description],
        T.[Version],
        T.[IsEnabled],
        T.[CreatedAtUtc],
        T.[UpdatedAtUtc],

        (
            SELECT COUNT_BIG(*)
            FROM [templates].[TemplateItems] AS TI
            WHERE TI.[TemplateId] = T.[Id]
        ) AS [ItemCount],

        (
            SELECT COUNT_BIG(*)
            FROM [templates].[TemplateTriggers] AS TT
            WHERE TT.[TemplateId] = T.[Id]
        ) AS [TriggerCount],

        (
            SELECT COUNT_BIG(*)
            FROM [templates].[HostTemplates] AS HT
            WHERE HT.[TemplateId] = T.[Id]
        ) AS [HostCount],

        (
            SELECT COUNT_BIG(*)
            FROM [templates].[HostTemplates] AS HT
            WHERE
                HT.[TemplateId] = T.[Id]
                AND HT.[AppliedVersion] < T.[Version]
        ) AS [OutdatedHostCount]

    FROM [PagedTemplates] AS T

    ORDER BY
        T.[Name],
        T.[Id];

    SELECT
        COUNT_BIG(*) AS [TotalCount]
    FROM [templates].[Templates] AS T
    WHERE
        (
            @Search IS NULL
            OR T.[Name] LIKE @SearchPattern ESCAPE N'\'
            OR T.[DisplayName] LIKE @SearchPattern ESCAPE N'\'
            OR T.[Description] LIKE @SearchPattern ESCAPE N'\'
        )
        AND
        (
            @IsEnabled IS NULL
            OR T.[IsEnabled] = @IsEnabled
        );
END;
GO