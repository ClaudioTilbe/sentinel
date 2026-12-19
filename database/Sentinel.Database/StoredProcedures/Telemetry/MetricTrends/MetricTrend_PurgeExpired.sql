CREATE PROCEDURE [telemetry].[MetricTrend_PurgeExpired]
    @RetentionDays INT,
    @BatchSize INT = 10000
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @RetentionDays IS NULL
        OR @RetentionDays NOT BETWEEN 1 AND 36500
        THROW 52024, 'Trend retention must be between 1 and 36500 days.', 1;

    IF @BatchSize IS NULL
        OR @BatchSize NOT BETWEEN 1 AND 100000
        THROW 52016, 'Batch size must be between 1 and 100000.', 1;

    DECLARE @CurrentUtc DATETIME2(7) =
        SYSUTCDATETIME();

    DECLARE @ExpirationUtc DATETIME2(7) =
        DATETRUNC(
            HOUR,
            DATEADD(DAY, -@RetentionDays, @CurrentUtc)
        );

    ;WITH [ExpiredTrends] AS
    (
        SELECT TOP (@BatchSize)
            MT.[ItemId],
            MT.[HourUtc]
        FROM [telemetry].[MetricTrends] AS MT
        WHERE MT.[HourUtc] < @ExpirationUtc
        ORDER BY
            MT.[HourUtc] ASC,
            MT.[ItemId] ASC
    )
    DELETE MT
    FROM [telemetry].[MetricTrends] AS MT
    INNER JOIN [ExpiredTrends] AS ET
        ON ET.[ItemId] = MT.[ItemId]
        AND ET.[HourUtc] = MT.[HourUtc];

    SELECT @@ROWCOUNT AS [DeletedCount];
END;
GO