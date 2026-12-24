CREATE PROCEDURE [templates].[TemplateItem_GetByTemplateId]
    @TemplateId BIGINT,
    @Search NVARCHAR(256) = NULL,
    @ItemType INT = NULL,
    @ValueType INT = NULL,
    @IsEnabled BIT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    SET @Search = NULLIF(TRIM(@Search), N'');

    IF @ItemType IS NOT NULL
        AND @ItemType NOT IN (1, 2, 3, 4, 5)
        THROW 55012, 'Invalid item type.', 1;

    IF @ValueType IS NOT NULL
        AND @ValueType NOT IN (1, 2, 3, 4)
        THROW 55013, 'Invalid value type.', 1;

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

    SELECT
        TI.[Id],
        TI.[TemplateId],
        TI.[Name],
        TI.[Key],
        TI.[ItemType],
        TI.[ValueType],
        TI.[ParametersJson],
        TI.[Unit],
        TI.[IntervalSeconds],
        TI.[TimeoutSeconds],
        TI.[HistoryRetentionDays],
        TI.[IsEnabled]
    FROM [templates].[TemplateItems] AS TI
    WHERE
        TI.[TemplateId] = @TemplateId
        AND
        (
            @Search IS NULL
            OR TI.[Name] LIKE @SearchPattern ESCAPE N'\'
            OR TI.[Key] LIKE @SearchPattern ESCAPE N'\'
        )
        AND
        (
            @ItemType IS NULL
            OR TI.[ItemType] = @ItemType
        )
        AND
        (
            @ValueType IS NULL
            OR TI.[ValueType] = @ValueType
        )
        AND
        (
            @IsEnabled IS NULL
            OR TI.[IsEnabled] = @IsEnabled
        )
    ORDER BY
        TI.[Name],
        TI.[Id]
    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    SELECT
        COUNT_BIG(*) AS [TotalCount]
    FROM [templates].[TemplateItems] AS TI
    WHERE
        TI.[TemplateId] = @TemplateId
        AND
        (
            @Search IS NULL
            OR TI.[Name] LIKE @SearchPattern ESCAPE N'\'
            OR TI.[Key] LIKE @SearchPattern ESCAPE N'\'
        )
        AND
        (
            @ItemType IS NULL
            OR TI.[ItemType] = @ItemType
        )
        AND
        (
            @ValueType IS NULL
            OR TI.[ValueType] = @ValueType
        )
        AND
        (
            @IsEnabled IS NULL
            OR TI.[IsEnabled] = @IsEnabled
        );
END;
GO