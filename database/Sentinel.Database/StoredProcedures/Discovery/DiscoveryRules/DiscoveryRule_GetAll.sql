CREATE PROCEDURE [discovery].[DiscoveryRule_GetAll]
    @Search NVARCHAR(256) = NULL,
    @Status INT = NULL,
    @IsEnabled BIT = NULL,
    @ProxyId BIGINT = NULL,
    @DirectOnly BIT = 0,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    SET @Search = NULLIF(TRIM(@Search), N'');

    IF @Status IS NOT NULL
        AND @Status NOT IN (0, 1, 2, 3)
        THROW 57006, 'Invalid discovery rule status.', 1;

    IF @PageNumber IS NULL OR @PageNumber < 1
        THROW 57007, 'Invalid page number.', 1;

    IF @PageSize IS NULL
        OR @PageSize NOT BETWEEN 1 AND 500
        THROW 57008, 'Page size must be between 1 and 500.', 1;

    IF @DirectOnly IS NULL
        THROW 57009, 'Direct execution filter is required.', 1;

    IF @DirectOnly = 1 AND @ProxyId IS NOT NULL
        THROW 57010, 'Direct execution and proxy filters cannot be combined.', 1;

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

    ;WITH PagedRules AS
    (
        SELECT
            R.[Id],
            R.[ProxyId],
            R.[Name],
            R.[Description],
            R.[IpRange],
            R.[IntervalSeconds],
            R.[MaxConcurrency],
            R.[Status],
            R.[LastExecutionStartedAtUtc],
            R.[LastExecutionCompletedAtUtc],
            R.[LastSuccessfulExecutionAtUtc],
            R.[LastError],
            R.[IsEnabled],
            R.[CreatedAtUtc],
            R.[UpdatedAtUtc]

        FROM [discovery].[DiscoveryRules] AS R

        WHERE
            (
                @Search IS NULL
                OR R.[Name] LIKE @SearchPattern ESCAPE N'\'
                OR R.[Description] LIKE @SearchPattern ESCAPE N'\'
                OR R.[IpRange] LIKE @SearchPattern ESCAPE N'\'
            )
            AND (@Status IS NULL OR R.[Status] = @Status)
            AND (@IsEnabled IS NULL OR R.[IsEnabled] = @IsEnabled)
            AND (@ProxyId IS NULL OR R.[ProxyId] = @ProxyId)
            AND (@DirectOnly = 0 OR R.[ProxyId] IS NULL)

        ORDER BY R.[Name], R.[Id]

        OFFSET @Offset ROWS
        FETCH NEXT @PageSize ROWS ONLY
    )
    SELECT
        R.[Id],
        R.[ProxyId],
        R.[Name],
        R.[Description],
        R.[IpRange],
        R.[IntervalSeconds],
        R.[MaxConcurrency],
        R.[Status],
        R.[LastExecutionStartedAtUtc],
        R.[LastExecutionCompletedAtUtc],
        R.[LastSuccessfulExecutionAtUtc],
        R.[LastError],
        R.[IsEnabled],
        R.[CreatedAtUtc],
        R.[UpdatedAtUtc],

        P.[Name] AS [ProxyName],

        (
            SELECT COUNT_BIG(*)
            FROM [discovery].[DiscoveryChecks] AS C
            WHERE C.[DiscoveryRuleId] = R.[Id]
        ) AS [CheckCount],

        (
            SELECT COUNT_BIG(*)
            FROM [discovery].[DiscoveryChecks] AS C
            WHERE
                C.[DiscoveryRuleId] = R.[Id]
                AND C.[IsEnabled] = 1
        ) AS [EnabledCheckCount],

        (
            SELECT COUNT_BIG(*)
            FROM [discovery].[DiscoveredHosts] AS H
            WHERE H.[DiscoveryRuleId] = R.[Id]
        ) AS [DiscoveredHostCount],

        (
            SELECT COUNT_BIG(*)
            FROM [discovery].[DiscoveredHosts] AS H
            WHERE
                H.[DiscoveryRuleId] = R.[Id]
                AND H.[HostId] IS NOT NULL
        ) AS [ImportedHostCount]

    FROM PagedRules AS R

    LEFT JOIN [distributed].[Proxies] AS P
        ON P.[Id] = R.[ProxyId]

    ORDER BY R.[Name], R.[Id];

    SELECT COUNT_BIG(*) AS [TotalCount]

    FROM [discovery].[DiscoveryRules] AS R

    WHERE
        (
            @Search IS NULL
            OR R.[Name] LIKE @SearchPattern ESCAPE N'\'
            OR R.[Description] LIKE @SearchPattern ESCAPE N'\'
            OR R.[IpRange] LIKE @SearchPattern ESCAPE N'\'
        )
        AND (@Status IS NULL OR R.[Status] = @Status)
        AND (@IsEnabled IS NULL OR R.[IsEnabled] = @IsEnabled)
        AND (@ProxyId IS NULL OR R.[ProxyId] = @ProxyId)
        AND (@DirectOnly = 0 OR R.[ProxyId] IS NULL);
END;
GO