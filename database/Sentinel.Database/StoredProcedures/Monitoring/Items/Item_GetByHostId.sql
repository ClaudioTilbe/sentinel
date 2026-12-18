CREATE PROCEDURE [monitoring].[Item_GetByHostId]
    @HostId BIGINT,
    @Search NVARCHAR(256) = NULL,
    @ItemType INT = NULL,
    @ValueType INT = NULL,
    @IsEnabled BIT = NULL,
    @TemplateId BIGINT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    IF @PageNumber IS NULL OR @PageNumber < 1
        THROW 51004, 'Page number must be greater than zero.', 1;

    IF @PageSize IS NULL OR @PageSize NOT BETWEEN 1 AND 500
        THROW 51005, 'Page size must be between 1 and 500.', 1;

    IF @ItemType IS NOT NULL
        AND @ItemType NOT IN (1, 2, 3, 4, 5)
        THROW 51034, 'Invalid item type.', 1;

    IF @ValueType IS NOT NULL
        AND @ValueType NOT IN (1, 2, 3, 4)
        THROW 51035, 'Invalid item value type.', 1;

    SET @Search = NULLIF(TRIM(@Search), N'');

    DECLARE @SearchPattern NVARCHAR(1024);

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

    SELECT
        [I].[Id],
        [I].[HostId],
        [I].[HostInterfaceId],
        [I].[TemplateId],
        [I].[TemplateItemId],
        [I].[Name],
        [I].[Key],
        [I].[ItemType],
        [I].[ValueType],
        [I].[ParametersJson],
        [I].[Unit],
        [I].[IntervalSeconds],
        [I].[TimeoutSeconds],
        [I].[HistoryRetentionDays],
        [I].[IsEnabled]
    FROM [monitoring].[Items] AS [I]
    WHERE [I].[HostId] = @HostId
        AND
        (
            @Search IS NULL
            OR [I].[Name] LIKE @SearchPattern ESCAPE N'\'
            OR [I].[Key] LIKE @SearchPattern ESCAPE N'\'
        )
        AND
        (
            @ItemType IS NULL
            OR [I].[ItemType] = @ItemType
        )
        AND
        (
            @ValueType IS NULL
            OR [I].[ValueType] = @ValueType
        )
        AND
        (
            @IsEnabled IS NULL
            OR [I].[IsEnabled] = @IsEnabled
        )
        AND
        (
            @TemplateId IS NULL
            OR [I].[TemplateId] = @TemplateId
        )
    ORDER BY
        [I].[Name],
        [I].[Id]
    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    SELECT
        COUNT_BIG(*) AS [TotalCount]
    FROM [monitoring].[Items] AS [I]
    WHERE [I].[HostId] = @HostId
        AND
        (
            @Search IS NULL
            OR [I].[Name] LIKE @SearchPattern ESCAPE N'\'
            OR [I].[Key] LIKE @SearchPattern ESCAPE N'\'
        )
        AND
        (
            @ItemType IS NULL
            OR [I].[ItemType] = @ItemType
        )
        AND
        (
            @ValueType IS NULL
            OR [I].[ValueType] = @ValueType
        )
        AND
        (
            @IsEnabled IS NULL
            OR [I].[IsEnabled] = @IsEnabled
        )
        AND
        (
            @TemplateId IS NULL
            OR [I].[TemplateId] = @TemplateId
        );
END;
GO