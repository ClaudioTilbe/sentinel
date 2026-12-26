CREATE PROCEDURE [discovery].[DiscoveryCheck_GetByRuleId]
    @DiscoveryRuleId BIGINT,
    @Search NVARCHAR(128) = NULL,
    @CheckType INT = NULL,
    @IsEnabled BIT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    SET @Search = NULLIF(TRIM(@Search), N'');

    IF @CheckType IS NOT NULL
        AND @CheckType NOT IN (1, 2, 3, 4, 5)
        THROW 57021, 'Invalid discovery check type.', 1;

    IF @PageNumber IS NULL OR @PageNumber < 1
        THROW 57007, 'Invalid page number.', 1;

    IF @PageSize IS NULL
        OR @PageSize NOT BETWEEN 1 AND 500
        THROW 57008, 'Page size must be between 1 and 500.', 1;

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

    ;WITH PagedChecks AS
    (
        SELECT
            C.[Id],
            C.[DiscoveryRuleId],
            C.[CredentialId],
            C.[Name],
            C.[CheckType],
            C.[Port],
            C.[ParametersJson],
            C.[TimeoutSeconds],
            C.[IsEnabled]

        FROM [discovery].[DiscoveryChecks] AS C

        WHERE
            C.[DiscoveryRuleId] = @DiscoveryRuleId

            AND
            (
                @Search IS NULL
                OR C.[Name] LIKE @SearchPattern ESCAPE N'\'
            )

            AND (@CheckType IS NULL OR C.[CheckType] = @CheckType)
            AND (@IsEnabled IS NULL OR C.[IsEnabled] = @IsEnabled)

        ORDER BY C.[Name], C.[Id]

        OFFSET @Offset ROWS
        FETCH NEXT @PageSize ROWS ONLY
    )
    SELECT
        C.[Id],
        C.[DiscoveryRuleId],
        C.[CredentialId],
        C.[Name],
        C.[CheckType],
        C.[Port],
        C.[ParametersJson],
        C.[TimeoutSeconds],
        C.[IsEnabled],

        CR.[Name] AS [CredentialName],
        CR.[IsEnabled] AS [CredentialIsEnabled],

        (
            SELECT COUNT_BIG(*)
            FROM [discovery].[DiscoveredServices] AS S
            WHERE S.[DiscoveryCheckId] = C.[Id]
        ) AS [DiscoveredServiceCount],

        (
            SELECT COUNT_BIG(*)
            FROM [discovery].[DiscoveredServices] AS S
            WHERE
                S.[DiscoveryCheckId] = C.[Id]
                AND S.[Status] = 1
        ) AS [AvailableServiceCount]

    FROM PagedChecks AS C

    LEFT JOIN [security].[Credentials] AS CR
        ON CR.[Id] = C.[CredentialId]

    ORDER BY C.[Name], C.[Id];

    SELECT COUNT_BIG(*) AS [TotalCount]

    FROM [discovery].[DiscoveryChecks] AS C

    WHERE
        C.[DiscoveryRuleId] = @DiscoveryRuleId

        AND
        (
            @Search IS NULL
            OR C.[Name] LIKE @SearchPattern ESCAPE N'\'
        )

        AND (@CheckType IS NULL OR C.[CheckType] = @CheckType)
        AND (@IsEnabled IS NULL OR C.[IsEnabled] = @IsEnabled);
END;
GO