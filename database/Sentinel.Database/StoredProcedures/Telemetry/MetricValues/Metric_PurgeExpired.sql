CREATE PROCEDURE [telemetry].[Metric_PurgeExpired]
    @AggregatedBeforeUtc DATETIME2(7),
    @BatchSize INT = 10000
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @BatchSize IS NULL
        OR @BatchSize NOT BETWEEN 1 AND 100000
        THROW 52016, 'Batch size must be between 1 and 100000.', 1;

    IF @AggregatedBeforeUtc IS NULL
        THROW 52017, 'Aggregation cutoff is required.', 1;

    DECLARE @CurrentUtc DATETIME2(7) = SYSUTCDATETIME();

    IF @AggregatedBeforeUtc > @CurrentUtc
        THROW 52018, 'Aggregation cutoff cannot be in the future.', 1;

    IF DATEPART(MINUTE, @AggregatedBeforeUtc) <> 0
        OR DATEPART(SECOND, @AggregatedBeforeUtc) <> 0
        OR DATEPART(NANOSECOND, @AggregatedBeforeUtc) <> 0
        THROW 52019, 'Aggregation cutoff must be aligned to an hour.', 1;

    ;WITH [ExpiredMetrics] AS
    (
        SELECT TOP (@BatchSize)
            MV.[Id]
        FROM [telemetry].[MetricValues] AS MV
        INNER JOIN [monitoring].[Items] AS I
            ON I.[Id] = MV.[ItemId]
        WHERE MV.[TimestampUtc] <
            DATEADD(
                DAY,
                -I.[HistoryRetentionDays],
                @CurrentUtc
            )
            AND MV.[TimestampUtc] < @AggregatedBeforeUtc
        ORDER BY
            MV.[TimestampUtc] ASC,
            MV.[Id] ASC
    )
    DELETE MV
    FROM [telemetry].[MetricValues] AS MV
    INNER JOIN [ExpiredMetrics] AS EM
        ON EM.[Id] = MV.[Id];

    SELECT @@ROWCOUNT AS [DeletedCount];
END;
GO