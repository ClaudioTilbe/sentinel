CREATE PROCEDURE [templates].[HostTemplate_GetByTemplateId]
    @TemplateId BIGINT,
    @Search NVARCHAR(256) = NULL,
    @IsEnabled BIT = NULL,
    @NeedsSynchronization BIT = NULL,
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

    SELECT
        HT.[HostId],
        HT.[TemplateId],
        H.[Name],
        H.[DisplayName],
        H.[IsEnabled],
        HT.[AppliedVersion],
        T.[Version] AS [CurrentVersion],
        HT.[AppliedAtUtc],
        HT.[LastSyncAtUtc],

        CAST
        (
            CASE
                WHEN HT.[AppliedVersion] <> T.[Version]
                    THEN 1
                ELSE 0
            END
            AS BIT
        ) AS [NeedsSynchronization]

    FROM [templates].[HostTemplates] AS HT

    INNER JOIN [monitoring].[Hosts] AS H
        ON H.[Id] = HT.[HostId]

    INNER JOIN [templates].[Templates] AS T
        ON T.[Id] = HT.[TemplateId]

    WHERE
        HT.[TemplateId] = @TemplateId
        AND
        (
            @Search IS NULL
            OR H.[Name] LIKE @SearchPattern ESCAPE N'\'
            OR H.[DisplayName] LIKE @SearchPattern ESCAPE N'\'
        )
        AND
        (
            @IsEnabled IS NULL
            OR H.[IsEnabled] = @IsEnabled
        )
        AND
        (
            @NeedsSynchronization IS NULL
            OR @NeedsSynchronization =
                CASE
                    WHEN HT.[AppliedVersion] <> T.[Version]
                        THEN 1
                    ELSE 0
                END
        )

    ORDER BY
        H.[Name],
        H.[Id]

    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    SELECT
        COUNT_BIG(*) AS [TotalCount]

    FROM [templates].[HostTemplates] AS HT

    INNER JOIN [monitoring].[Hosts] AS H
        ON H.[Id] = HT.[HostId]

    INNER JOIN [templates].[Templates] AS T
        ON T.[Id] = HT.[TemplateId]

    WHERE
        HT.[TemplateId] = @TemplateId
        AND
        (
            @Search IS NULL
            OR H.[Name] LIKE @SearchPattern ESCAPE N'\'
            OR H.[DisplayName] LIKE @SearchPattern ESCAPE N'\'
        )
        AND
        (
            @IsEnabled IS NULL
            OR H.[IsEnabled] = @IsEnabled
        )
        AND
        (
            @NeedsSynchronization IS NULL
            OR @NeedsSynchronization =
                CASE
                    WHEN HT.[AppliedVersion] <> T.[Version]
                        THEN 1
                    ELSE 0
                END
        );
END;
GO