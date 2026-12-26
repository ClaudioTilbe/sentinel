CREATE PROCEDURE [discovery].[DiscoveryRule_GetDue]
    @ProxyId BIGINT = NULL,
    @BatchSize INT = 100
AS
BEGIN
    SET NOCOUNT ON;

    IF @BatchSize IS NULL
        OR @BatchSize NOT BETWEEN 1 AND 10000
        THROW 57015, 'Batch size must be between 1 and 10000.', 1;

    DECLARE @NowUtc DATETIME2(7) =
        SYSUTCDATETIME();

    SELECT TOP (@BatchSize)
        R.[Id],
        R.[ProxyId],
        R.[Name],
        R.[IpRange],
        R.[IntervalSeconds],
        R.[MaxConcurrency],
        R.[Status],
        R.[LastExecutionStartedAtUtc],
        R.[LastExecutionCompletedAtUtc],
        R.[LastSuccessfulExecutionAtUtc]

    FROM [discovery].[DiscoveryRules] AS R

    LEFT JOIN [distributed].[Proxies] AS P
        ON P.[Id] = R.[ProxyId]

    WHERE
        R.[IsEnabled] = 1
        AND R.[Status] <> 1

        AND
        (
            (
                @ProxyId IS NULL
                AND R.[ProxyId] IS NULL
            )
            OR
            (
                R.[ProxyId] = @ProxyId
                AND P.[IsEnabled] = 1
            )
        )

        AND
        (
            R.[LastExecutionStartedAtUtc] IS NULL

            OR DATEDIFF_BIG
            (
                MILLISECOND,
                R.[LastExecutionStartedAtUtc],
                @NowUtc
            ) >= CAST(R.[IntervalSeconds] AS BIGINT) * 1000
        )

        AND EXISTS
        (
            SELECT 1
            FROM [discovery].[DiscoveryChecks] AS C
            WHERE
                C.[DiscoveryRuleId] = R.[Id]
                AND C.[IsEnabled] = 1
        )

    ORDER BY
        R.[LastExecutionStartedAtUtc],
        R.[Id];
END;
GO