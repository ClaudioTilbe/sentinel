CREATE PROCEDURE [templates].[TemplateTrigger_GetByTemplateId]
    @TemplateId BIGINT,
    @Search NVARCHAR(256) = NULL,
    @Severity INT = NULL,
    @IsEnabled BIT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    SET @Search = NULLIF(TRIM(@Search), N'');

    IF @Severity IS NOT NULL
        AND @Severity NOT IN (1, 2, 3, 4, 5)
        THROW 55024, 'Invalid trigger severity.', 1;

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

    ;WITH [PagedTriggers] AS
    (
        SELECT
            TT.[Id],
            TT.[TemplateId],
            TT.[Name],
            TT.[Severity],
            TT.[Operator],
            TT.[Aggregation],
            TT.[Threshold],
            TT.[RecoveryThreshold],
            TT.[EvaluationWindowSeconds],
            TT.[IsEnabled]
        FROM [templates].[TemplateTriggers] AS TT
        WHERE
            TT.[TemplateId] = @TemplateId
            AND
            (
                @Search IS NULL
                OR TT.[Name] LIKE @SearchPattern ESCAPE N'\'
            )
            AND
            (
                @Severity IS NULL
                OR TT.[Severity] = @Severity
            )
            AND
            (
                @IsEnabled IS NULL
                OR TT.[IsEnabled] = @IsEnabled
            )
        ORDER BY
            TT.[Severity] DESC,
            TT.[Name],
            TT.[Id]
        OFFSET @Offset ROWS
        FETCH NEXT @PageSize ROWS ONLY
    )

    SELECT
        TT.[Id],
        TT.[TemplateId],
        TT.[Name],
        TT.[Severity],
        TT.[Operator],
        TT.[Aggregation],
        TT.[Threshold],
        TT.[RecoveryThreshold],
        TT.[EvaluationWindowSeconds],
        TT.[IsEnabled],

        (
            SELECT COUNT_BIG(*)
            FROM [templates].[TemplateTriggerItems] AS TTI
            WHERE
                TTI.[TemplateId] = TT.[TemplateId]
                AND TTI.[TemplateTriggerId] = TT.[Id]
        ) AS [ItemCount]

    FROM [PagedTriggers] AS TT

    ORDER BY
        TT.[Severity] DESC,
        TT.[Name],
        TT.[Id];

    SELECT
        COUNT_BIG(*) AS [TotalCount]
    FROM [templates].[TemplateTriggers] AS TT
    WHERE
        TT.[TemplateId] = @TemplateId
        AND
        (
            @Search IS NULL
            OR TT.[Name] LIKE @SearchPattern ESCAPE N'\'
        )
        AND
        (
            @Severity IS NULL
            OR TT.[Severity] = @Severity
        )
        AND
        (
            @IsEnabled IS NULL
            OR TT.[IsEnabled] = @IsEnabled
        );
END;
GO