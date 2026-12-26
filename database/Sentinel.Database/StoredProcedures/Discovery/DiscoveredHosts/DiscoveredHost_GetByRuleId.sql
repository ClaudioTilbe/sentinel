CREATE PROCEDURE [discovery].[DiscoveredHost_GetByRuleId]
    @DiscoveryRuleId BIGINT,
    @Search NVARCHAR(256) = NULL,
    @Status INT = NULL,
    @IsImported BIT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    SET @Search = NULLIF(TRIM(@Search), N'');

    IF @Status IS NOT NULL
        AND @Status NOT IN (0, 1, 2)
        THROW 57037, 'Invalid discovery host status.', 1;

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

    ;WITH PagedHosts AS
    (
        SELECT
            D.[Id],
            D.[DiscoveryRuleId],
            D.[HostId],
            D.[IpAddress],
            D.[DnsName],
            D.[MacAddress],
            D.[SystemName],
            D.[SystemDescription],
            D.[Status],
            D.[ConsecutiveFailures],
            D.[FirstSeenAtUtc],
            D.[LastSeenAtUtc],
            D.[LastCheckedAtUtc],
            D.[LastStatusChangeAtUtc],
            D.[ImportedAtUtc]

        FROM [discovery].[DiscoveredHosts] AS D

        WHERE
            D.[DiscoveryRuleId] = @DiscoveryRuleId

            AND (@Status IS NULL OR D.[Status] = @Status)

            AND
            (
                @IsImported IS NULL
                OR (@IsImported = 1 AND D.[HostId] IS NOT NULL)
                OR (@IsImported = 0 AND D.[HostId] IS NULL)
            )

            AND
            (
                @Search IS NULL
                OR D.[IpAddress] LIKE @SearchPattern ESCAPE N'\'
                OR D.[DnsName] LIKE @SearchPattern ESCAPE N'\'
                OR D.[SystemName] LIKE @SearchPattern ESCAPE N'\'
                OR D.[MacAddress] LIKE @SearchPattern ESCAPE N'\'
            )

        ORDER BY D.[LastSeenAtUtc] DESC, D.[Id]

        OFFSET @Offset ROWS
        FETCH NEXT @PageSize ROWS ONLY
    )

    SELECT
        D.[Id],
        D.[DiscoveryRuleId],
        D.[HostId],
        D.[IpAddress],
        D.[DnsName],
        D.[MacAddress],
        D.[SystemName],
        D.[SystemDescription],
        D.[Status],
        D.[ConsecutiveFailures],
        D.[FirstSeenAtUtc],
        D.[LastSeenAtUtc],
        D.[LastCheckedAtUtc],
        D.[LastStatusChangeAtUtc],
        D.[ImportedAtUtc],

        H.[Name] AS [HostName],
        H.[DisplayName] AS [HostDisplayName],

        CAST(
            CASE WHEN D.[HostId] IS NOT NULL THEN 1 ELSE 0 END
            AS BIT
        ) AS [IsImported],

        (
            SELECT COUNT_BIG(*)
            FROM [discovery].[DiscoveredServices] AS S
            WHERE S.[DiscoveredHostId] = D.[Id]
        ) AS [DiscoveredServiceCount],

        (
            SELECT COUNT_BIG(*)
            FROM [discovery].[DiscoveredServices] AS S
            INNER JOIN [discovery].[DiscoveryChecks] AS C
                ON C.[Id] = S.[DiscoveryCheckId]
            WHERE
                S.[DiscoveredHostId] = D.[Id]
                AND S.[Status] = 1
                AND C.[IsEnabled] = 1
        ) AS [AvailableServiceCount]

    FROM PagedHosts AS D

    LEFT JOIN [monitoring].[Hosts] AS H
        ON H.[Id] = D.[HostId]

    ORDER BY D.[LastSeenAtUtc] DESC, D.[Id];

    SELECT COUNT_BIG(*) AS [TotalCount]

    FROM [discovery].[DiscoveredHosts] AS D

    WHERE
        D.[DiscoveryRuleId] = @DiscoveryRuleId

        AND (@Status IS NULL OR D.[Status] = @Status)

        AND
        (
            @IsImported IS NULL
            OR (@IsImported = 1 AND D.[HostId] IS NOT NULL)
            OR (@IsImported = 0 AND D.[HostId] IS NULL)
        )

        AND
        (
            @Search IS NULL
            OR D.[IpAddress] LIKE @SearchPattern ESCAPE N'\'
            OR D.[DnsName] LIKE @SearchPattern ESCAPE N'\'
            OR D.[SystemName] LIKE @SearchPattern ESCAPE N'\'
            OR D.[MacAddress] LIKE @SearchPattern ESCAPE N'\'
        );
END;
GO