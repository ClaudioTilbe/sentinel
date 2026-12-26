CREATE PROCEDURE [discovery].[DiscoveryRule_TryStartExecution]
    @Id BIGINT,
    @SourceProxyId BIGINT = NULL,
    @ForceExecution BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @ForceExecution IS NULL
        THROW 57016, 'Force execution flag is required.', 1;

    DECLARE @NowUtc DATETIME2(7) =
        SYSUTCDATETIME();

    DECLARE @Started TABLE
    (
        [Id] BIGINT,
        [ExecutionStartedAtUtc] DATETIME2(7)
    );

    UPDATE R
    SET
        [Status] = 1,

        [LastExecutionStartedAtUtc] =
            CASE
                WHEN R.[LastExecutionStartedAtUtc] >= @NowUtc
                THEN DATEADD
                (
                    NANOSECOND,
                    100,
                    R.[LastExecutionStartedAtUtc]
                )
                ELSE @NowUtc
            END,

        [LastExecutionCompletedAtUtc] = NULL,
        [LastError] = NULL

    OUTPUT
        INSERTED.[Id],
        INSERTED.[LastExecutionStartedAtUtc]

    INTO @Started
    (
        [Id],
        [ExecutionStartedAtUtc]
    )

    FROM [discovery].[DiscoveryRules] AS R
        WITH (UPDLOCK, HOLDLOCK)

    LEFT JOIN [distributed].[Proxies] AS P
        ON P.[Id] = R.[ProxyId]

    WHERE
        R.[Id] = @Id
        AND R.[IsEnabled] = 1
        AND R.[Status] <> 1

        AND
        (
            (
                R.[ProxyId] IS NULL
                AND @SourceProxyId IS NULL
            )
            OR
            (
                R.[ProxyId] = @SourceProxyId
                AND P.[IsEnabled] = 1
            )
        )

        AND
        (
            @ForceExecution = 1

            OR R.[LastExecutionStartedAtUtc] IS NULL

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
                WITH (HOLDLOCK)
            WHERE
                C.[DiscoveryRuleId] = R.[Id]
                AND C.[IsEnabled] = 1
        );

    SELECT
        @Id AS [Id],

        CAST
        (
            CASE
                WHEN S.[Id] IS NOT NULL THEN 1
                ELSE 0
            END AS BIT
        ) AS [Started],

        S.[ExecutionStartedAtUtc]

    FROM (SELECT 1 AS [Result]) AS X

    LEFT JOIN @Started AS S
        ON S.[Id] = @Id;
END;
GO