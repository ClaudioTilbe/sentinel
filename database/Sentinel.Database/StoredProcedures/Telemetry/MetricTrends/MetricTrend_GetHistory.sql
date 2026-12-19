CREATE PROCEDURE [telemetry].[MetricTrend_GetHistory]
    @ItemId BIGINT,
    @FromUtc DATETIME2(7),
    @ToUtc DATETIME2(7),
    @PageNumber INT = 1,
    @PageSize INT = 1000
AS
BEGIN
    SET NOCOUNT ON;

    IF @ItemId IS NULL
        THROW 52001, 'Item identifier is required.', 1;

    IF @FromUtc IS NULL OR @ToUtc IS NULL
        THROW 52011, 'History date range is required.', 1;

    IF @FromUtc >= @ToUtc
        THROW 52012, 'Invalid history date range.', 1;

    IF @PageNumber IS NULL OR @PageNumber < 1
        THROW 52013, 'Invalid page number.', 1;

    IF @PageSize IS NULL OR @PageSize NOT BETWEEN 1 AND 10000
        THROW 52014, 'Page size must be between 1 and 10000.', 1;

    IF @FromUtc <> DATETRUNC(HOUR, @FromUtc)
        OR @ToUtc <> DATETRUNC(HOUR, @ToUtc)
        THROW 52020, 'Aggregation range must be aligned to full hours.', 1;

    DECLARE @Offset BIGINT =
        (CAST(@PageNumber AS BIGINT) - 1) * @PageSize;

    SELECT
        [ItemId],
        [HourUtc],
        [Count],
        [Minimum],
        [Maximum],
        [Average]
    FROM [telemetry].[MetricTrends]
    WHERE [ItemId] = @ItemId
        AND [HourUtc] >= @FromUtc
        AND [HourUtc] < @ToUtc
    ORDER BY [HourUtc] ASC
    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    SELECT
        COUNT_BIG(*) AS [TotalCount]
    FROM [telemetry].[MetricTrends]
    WHERE [ItemId] = @ItemId
        AND [HourUtc] >= @FromUtc
        AND [HourUtc] < @ToUtc;
END;
GO