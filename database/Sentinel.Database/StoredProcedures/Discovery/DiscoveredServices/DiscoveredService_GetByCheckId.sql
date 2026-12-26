CREATE PROCEDURE [discovery].[DiscoveredService_GetByCheckId]
    @DiscoveryCheckId BIGINT,
    @Status INT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    IF @Status IS NOT NULL
        AND @Status NOT IN (0, 1, 2)
        THROW 57048, 'Invalid discovered service status.', 1;

    IF @PageNumber IS NULL OR @PageNumber < 1
        THROW 57007, 'Invalid page number.', 1;

    IF @PageSize IS NULL
        OR @PageSize NOT BETWEEN 1 AND 500
        THROW 57008, 'Page size must be between 1 and 500.', 1;

    DECLARE @Offset BIGINT =
        (CAST(@PageNumber AS BIGINT) - 1) * @PageSize;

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
        S.[DiscoveryCheckId] = @DiscoveryCheckId

        AND
        (
            @Status IS NULL
            OR S.[Status] = @Status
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

    FROM [discovery].[DiscoveredServices]

    WHERE
        [DiscoveryCheckId] = @DiscoveryCheckId

        AND
        (
            @Status IS NULL
            OR [Status] = @Status
        );
END;
GO