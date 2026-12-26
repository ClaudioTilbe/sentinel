CREATE PROCEDURE [discovery].[DiscoveredService_GetByRuleId]
    @DiscoveryRuleId BIGINT,
    @Search NVARCHAR(256) = NULL,
    @Status INT = NULL,
    @CheckType INT = NULL,
    @IsCheckEnabled BIT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    SET @Search = NULLIF(TRIM(@Search), N'');

    IF @Status IS NOT NULL
        AND @Status NOT IN (0, 1, 2)
        THROW 57048, 'Invalid discovered service status.', 1;

    IF @CheckType IS NOT NULL
        AND @CheckType NOT IN (1, 2, 3, 4, 5)
        THROW 57051, 'Invalid discovery check type filter.', 1;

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

    SELECT
        S.[Id],
        S.[DiscoveryRuleId],
        S.[DiscoveredHostId],
        S.[DiscoveryCheckId],
        S.[ServiceName],
        S.[ServiceValue],
        S.[Status],
        S.[ConsecutiveFailures],
        S.[FirstSeenAtUtc],
        S.[LastSeenAtUtc],
        S.[LastCheckedAtUtc],
        S.[LastStatusChangeAtUtc],
        S.[LastError],

        H.[IpAddress],
        H.[DnsName],
        H.[SystemName],
        H.[HostId],

        H.[Status] AS [DiscoveredHostStatus],

        C.[Name] AS [DiscoveryCheckName],
        C.[CheckType],
        C.[Port],
        C.[IsEnabled] AS [DiscoveryCheckIsEnabled]

    FROM [discovery].[DiscoveredServices] AS S

    INNER JOIN [discovery].[DiscoveredHosts] AS H
        ON H.[DiscoveryRuleId] = S.[DiscoveryRuleId]
        AND H.[Id] = S.[DiscoveredHostId]

    INNER JOIN [discovery].[DiscoveryChecks] AS C
        ON C.[DiscoveryRuleId] = S.[DiscoveryRuleId]
        AND C.[Id] = S.[DiscoveryCheckId]

    WHERE
        S.[DiscoveryRuleId] = @DiscoveryRuleId

        AND
        (
            @Status IS NULL
            OR S.[Status] = @Status
        )

        AND
        (
            @CheckType IS NULL
            OR C.[CheckType] = @CheckType
        )

        AND
        (
            @IsCheckEnabled IS NULL
            OR C.[IsEnabled] = @IsCheckEnabled
        )

        AND
        (
            @Search IS NULL

            OR H.[IpAddress]
                LIKE @SearchPattern ESCAPE N'\'

            OR H.[DnsName]
                LIKE @SearchPattern ESCAPE N'\'

            OR H.[SystemName]
                LIKE @SearchPattern ESCAPE N'\'

            OR S.[ServiceName]
                LIKE @SearchPattern ESCAPE N'\'

            OR S.[ServiceValue]
                LIKE @SearchPattern ESCAPE N'\'

            OR C.[Name]
                LIKE @SearchPattern ESCAPE N'\'
        )

    ORDER BY
        S.[LastSeenAtUtc] DESC,
        S.[Id]

    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    ------------------------------------------------------------
    -- Total matching records.
    ------------------------------------------------------------

    SELECT COUNT_BIG(*) AS [TotalCount]

    FROM [discovery].[DiscoveredServices] AS S

    INNER JOIN [discovery].[DiscoveredHosts] AS H
        ON H.[DiscoveryRuleId] = S.[DiscoveryRuleId]
        AND H.[Id] = S.[DiscoveredHostId]

    INNER JOIN [discovery].[DiscoveryChecks] AS C
        ON C.[DiscoveryRuleId] = S.[DiscoveryRuleId]
        AND C.[Id] = S.[DiscoveryCheckId]

    WHERE
        S.[DiscoveryRuleId] = @DiscoveryRuleId

        AND
        (
            @Status IS NULL
            OR S.[Status] = @Status
        )

        AND
        (
            @CheckType IS NULL
            OR C.[CheckType] = @CheckType
        )

        AND
        (
            @IsCheckEnabled IS NULL
            OR C.[IsEnabled] = @IsCheckEnabled
        )

        AND
        (
            @Search IS NULL

            OR H.[IpAddress]
                LIKE @SearchPattern ESCAPE N'\'

            OR H.[DnsName]
                LIKE @SearchPattern ESCAPE N'\'

            OR H.[SystemName]
                LIKE @SearchPattern ESCAPE N'\'

            OR S.[ServiceName]
                LIKE @SearchPattern ESCAPE N'\'

            OR S.[ServiceValue]
                LIKE @SearchPattern ESCAPE N'\'

            OR C.[Name]
                LIKE @SearchPattern ESCAPE N'\'
        );
END;
GO