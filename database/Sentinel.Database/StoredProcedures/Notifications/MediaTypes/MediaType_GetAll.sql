CREATE PROCEDURE [notifications].[MediaType_GetAll]
    @Search NVARCHAR(256) = NULL,
    @ChannelType INT = NULL,
    @IsEnabled BIT = NULL,
    @IsOperationallyEnabled BIT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    SET @Search = NULLIF(TRIM(@Search), N'');

    IF @ChannelType IS NOT NULL
        AND @ChannelType NOT IN (1, 2, 3, 4, 5, 6)
        THROW 58002, 'Invalid notification channel type.', 1;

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

    ;WITH FilteredMediaTypes AS
    (
        SELECT
            M.[Id],
            M.[CredentialId],
            M.[Name],
            M.[Description],
            M.[ChannelType],
            M.[MaxAttempts],
            M.[RetryIntervalSeconds],
            M.[TimeoutSeconds],
            M.[IsEnabled],
            M.[CreatedAtUtc],
            M.[UpdatedAtUtc],

            C.[Name] AS [CredentialName],
            C.[IsEnabled] AS [CredentialIsEnabled],

            CAST(
                CASE
                    WHEN M.[IsEnabled] = 1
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

        FROM [notifications].[MediaTypes] AS M

        LEFT JOIN [security].[Credentials] AS C
            ON C.[Id] = M.[CredentialId]

        WHERE
            (
                @ChannelType IS NULL
                OR M.[ChannelType] = @ChannelType
            )

            AND
            (
                @IsEnabled IS NULL
                OR M.[IsEnabled] = @IsEnabled
            )

            AND
            (
                @Search IS NULL
                OR M.[Name] LIKE @SearchPattern ESCAPE N'\'
                OR M.[Description] LIKE @SearchPattern ESCAPE N'\'
            )
    ),
    PagedMediaTypes AS
    (
        SELECT
            [Id],
            [CredentialId],
            [Name],
            [Description],
            [ChannelType],
            [MaxAttempts],
            [RetryIntervalSeconds],
            [TimeoutSeconds],
            [IsEnabled],
            [CreatedAtUtc],
            [UpdatedAtUtc],
            [CredentialName],
            [CredentialIsEnabled],
            [IsOperationallyEnabled]

        FROM FilteredMediaTypes

        WHERE
            @IsOperationallyEnabled IS NULL
            OR [IsOperationallyEnabled] = @IsOperationallyEnabled

        ORDER BY [Name], [Id]

        OFFSET @Offset ROWS
        FETCH NEXT @PageSize ROWS ONLY
    )

    SELECT
        M.[Id],
        M.[CredentialId],
        M.[Name],
        M.[Description],
        M.[ChannelType],
        M.[MaxAttempts],
        M.[RetryIntervalSeconds],
        M.[TimeoutSeconds],
        M.[IsEnabled],
        M.[CreatedAtUtc],
        M.[UpdatedAtUtc],
        M.[CredentialName],
        M.[CredentialIsEnabled],
        M.[IsOperationallyEnabled],

        (
            SELECT COUNT_BIG(*)

            FROM [notifications].[UserMedia] AS U

            WHERE U.[MediaTypeId] = M.[Id]
        ) AS [UserMediaCount],

        (
            SELECT COUNT_BIG(*)

            FROM [notifications].[ActionOperations] AS O

            WHERE O.[MediaTypeId] = M.[Id]
        ) AS [ActionOperationCount]

    FROM PagedMediaTypes AS M

    ORDER BY M.[Name], M.[Id];

    ------------------------------------------------------------
    -- Total matching records.
    ------------------------------------------------------------

    SELECT COUNT_BIG(*) AS [TotalCount]

    FROM [notifications].[MediaTypes] AS M

    LEFT JOIN [security].[Credentials] AS C
        ON C.[Id] = M.[CredentialId]

    WHERE
        (
            @ChannelType IS NULL
            OR M.[ChannelType] = @ChannelType
        )

        AND
        (
            @IsEnabled IS NULL
            OR M.[IsEnabled] = @IsEnabled
        )

        AND
        (
            @Search IS NULL
            OR M.[Name] LIKE @SearchPattern ESCAPE N'\'
            OR M.[Description] LIKE @SearchPattern ESCAPE N'\'
        )

        AND
        (
            @IsOperationallyEnabled IS NULL

            OR @IsOperationallyEnabled =
                CAST(
                    CASE
                        WHEN M.[IsEnabled] = 1
                            AND
                            (
                                M.[CredentialId] IS NULL
                                OR C.[IsEnabled] = 1
                            )
                        THEN 1
                        ELSE 0
                    END
                    AS BIT
                )
        );
END;
GO