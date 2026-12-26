CREATE PROCEDURE [notifications].[UserMedia_GetByMediaTypeId]
    @MediaTypeId BIGINT,
    @Search NVARCHAR(256) = NULL,
    @IsEnabled BIT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    SET @Search = NULLIF(TRIM(@Search), N'');

    IF @PageNumber IS NULL OR @PageNumber < 1
        THROW 58010, 'Invalid page number.', 1;

    IF @PageSize IS NULL
        OR @PageSize NOT BETWEEN 1 AND 500
        THROW 58011, 'Page size must be between 1 and 500.', 1;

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
        UM.[Id],
        UM.[UserId],
        UM.[MediaTypeId],
        UM.[Destination],
        UM.[MinimumSeverity],
        UM.[IsEnabled],
        UM.[CreatedAtUtc],

        U.[Username],
        U.[DisplayName] AS [UserDisplayName],
        U.[IsEnabled] AS [UserIsEnabled],

        M.[Name] AS [MediaTypeName],
        M.[ChannelType],
        M.[IsEnabled] AS [MediaTypeIsEnabled],

        C.[IsEnabled] AS [CredentialIsEnabled],

        CAST(
            CASE
                WHEN UM.[IsEnabled] = 1
                    AND U.[IsEnabled] = 1
                    AND M.[IsEnabled] = 1
                    AND
                    (
                        M.[CredentialId] IS NULL
                        OR C.[IsEnabled] = 1
                    )
                THEN 1
                ELSE 0
            END
            AS BIT
        ) AS [IsOperationallyEnabled]

    FROM [notifications].[UserMedia] AS UM

    INNER JOIN [security].[Users] AS U
        ON U.[Id] = UM.[UserId]

    INNER JOIN [notifications].[MediaTypes] AS M
        ON M.[Id] = UM.[MediaTypeId]

    LEFT JOIN [security].[Credentials] AS C
        ON C.[Id] = M.[CredentialId]

    WHERE
        UM.[MediaTypeId] = @MediaTypeId

        AND
        (
            @IsEnabled IS NULL
            OR UM.[IsEnabled] = @IsEnabled
        )

        AND
        (
            @Search IS NULL

            OR U.[Username]
                LIKE @SearchPattern ESCAPE N'\'

            OR U.[DisplayName]
                LIKE @SearchPattern ESCAPE N'\'

            OR UM.[Destination]
                LIKE @SearchPattern ESCAPE N'\'
        )

    ORDER BY
        U.[Username],
        UM.[Id]

    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    ------------------------------------------------------------
    -- Total matching records.
    ------------------------------------------------------------

    SELECT COUNT_BIG(*) AS [TotalCount]

    FROM [notifications].[UserMedia] AS UM

    INNER JOIN [security].[Users] AS U
        ON U.[Id] = UM.[UserId]

    WHERE
        UM.[MediaTypeId] = @MediaTypeId

        AND
        (
            @IsEnabled IS NULL
            OR UM.[IsEnabled] = @IsEnabled
        )

        AND
        (
            @Search IS NULL

            OR U.[Username]
                LIKE @SearchPattern ESCAPE N'\'

            OR U.[DisplayName]
                LIKE @SearchPattern ESCAPE N'\'

            OR UM.[Destination]
                LIKE @SearchPattern ESCAPE N'\'
        );
END;
GO