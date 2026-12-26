CREATE PROCEDURE [topology].[NetworkMap_GetAll]
    @Search NVARCHAR(256) = NULL,
    @IsEnabled BIT = NULL,
    @CreatedByUserId BIGINT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    IF @PageNumber IS NULL OR @PageNumber < 1
        THROW 59008, 'Invalid network map page number.', 1;

    IF @PageSize IS NULL OR @PageSize NOT BETWEEN 1 AND 500
        THROW 59009, 'Invalid network map page size.', 1;

    DECLARE @Offset BIGINT =
        (CONVERT(BIGINT, @PageNumber) - 1) * @PageSize;

    DECLARE @SearchPattern NVARCHAR(1024);

    SET @Search = NULLIF(TRIM(@Search), N'');

    IF @Search IS NOT NULL
    BEGIN

        SET @SearchPattern =
            N'%' +
            REPLACE
            (
                REPLACE
                (
                    REPLACE
                    (
                        REPLACE(@Search, N'~', N'~~'),
                        N'%', N'~%'
                    ),
                    N'_', N'~_'
                ),
                N'[', N'~['
            )
            + N'%';

    END;

    ------------------------------------------------------------
    -- Paginated results.
    ------------------------------------------------------------

    SELECT
        NM.[Id],
        NM.[CreatedByUserId],
        NM.[Name],
        NM.[Description],
        NM.[Width],
        NM.[Height],
        NM.[BackgroundColor],
        NM.[BackgroundAssetKey],
        NM.[GridSize],
        NM.[ShowGrid],
        NM.[SnapToGrid],
        NM.[IsEnabled],
        NM.[CreatedAtUtc],
        NM.[UpdatedAtUtc],
        NM.[RowVersion],

        U.[DisplayName] AS [CreatedByDisplayName],

        (
            SELECT COUNT_BIG(*)

            FROM [topology].[MapNodes] AS MN

            WHERE MN.[NetworkMapId] = NM.[Id]

        ) AS [NodeCount],

        (
            SELECT COUNT_BIG(*)

            FROM [topology].[MapLinks] AS ML

            WHERE ML.[NetworkMapId] = NM.[Id]

        ) AS [LinkCount]

    FROM [topology].[NetworkMaps] AS NM

    LEFT JOIN [security].[Users] AS U
        ON U.[Id] = NM.[CreatedByUserId]

    WHERE
        (
            @SearchPattern IS NULL

            OR NM.[Name] LIKE @SearchPattern ESCAPE N'~'

            OR NM.[Description] LIKE @SearchPattern ESCAPE N'~'
        )

        AND
        (
            @IsEnabled IS NULL
            OR NM.[IsEnabled] = @IsEnabled
        )

        AND
        (
            @CreatedByUserId IS NULL
            OR NM.[CreatedByUserId] = @CreatedByUserId
        )

    ORDER BY
        NM.[Name],
        NM.[Id]

    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    ------------------------------------------------------------
    -- Total matching records.
    ------------------------------------------------------------

    SELECT COUNT_BIG(*) AS [TotalCount]

    FROM [topology].[NetworkMaps] AS NM

    WHERE
        (
            @SearchPattern IS NULL

            OR NM.[Name] LIKE @SearchPattern ESCAPE N'~'

            OR NM.[Description] LIKE @SearchPattern ESCAPE N'~'
        )

        AND
        (
            @IsEnabled IS NULL
            OR NM.[IsEnabled] = @IsEnabled
        )

        AND
        (
            @CreatedByUserId IS NULL
            OR NM.[CreatedByUserId] = @CreatedByUserId
        );
END;
GO