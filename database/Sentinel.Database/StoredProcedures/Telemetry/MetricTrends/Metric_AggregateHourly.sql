CREATE PROCEDURE [telemetry].[Metric_AggregateHourly]
    @FromUtc DATETIME2(7),
    @ToUtc DATETIME2(7)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @FromUtc IS NULL OR @ToUtc IS NULL
        THROW 52011, 'History date range is required.', 1;

    IF @FromUtc >= @ToUtc
        THROW 52012, 'Invalid history date range.', 1;

    IF @FromUtc <> DATETRUNC(HOUR, @FromUtc)
        OR @ToUtc <> DATETRUNC(HOUR, @ToUtc)
        THROW 52020, 'Aggregation range must be aligned to full hours.', 1;

    IF @ToUtc > DATETRUNC(HOUR, SYSUTCDATETIME())
        THROW 52021, 'Cannot aggregate an incomplete or future hour.', 1;

    IF DATEDIFF_BIG(HOUR, @FromUtc, @ToUtc) > 24
        THROW 52022, 'Aggregation range cannot exceed 24 hours.', 1;

    DECLARE @UpdatedCount INT = 0;
    DECLARE @InsertedCount INT = 0;
    DECLARE @LockResult INT;

    BEGIN TRY
        BEGIN TRANSACTION;

        EXEC @LockResult = sys.sp_getapplock
            @Resource = N'Sentinel.Telemetry.MetricAggregation',
            @LockMode = 'Exclusive',
            @LockOwner = 'Transaction',
            @LockTimeout = 10000;

        IF @LockResult < 0
            THROW 52023, 'Could not acquire metric aggregation lock.', 1;

        CREATE TABLE #HourlyAggregates
        (
            [ItemId] BIGINT NOT NULL,
            [HourUtc] DATETIME2(7) NOT NULL,
            [Count] BIGINT NOT NULL,
            [Minimum] FLOAT(53) NOT NULL,
            [Maximum] FLOAT(53) NOT NULL,
            [Average] FLOAT(53) NOT NULL,

            PRIMARY KEY ([ItemId], [HourUtc])
        );

        INSERT INTO #HourlyAggregates
        (
            [ItemId],
            [HourUtc],
            [Count],
            [Minimum],
            [Maximum],
            [Average]
        )
        SELECT
            MV.[ItemId],
            DATETRUNC(HOUR, MV.[TimestampUtc]),
            COUNT_BIG(*),
            MIN(MV.[Value]),
            MAX(MV.[Value]),
            AVG(MV.[Value])
        FROM [telemetry].[MetricValues] AS MV
        WHERE MV.[TimestampUtc] >= @FromUtc
            AND MV.[TimestampUtc] < @ToUtc
        GROUP BY
            MV.[ItemId],
            DATETRUNC(HOUR, MV.[TimestampUtc]);

        -- Protect against floating-point rounding differences.
        UPDATE #HourlyAggregates
        SET [Average] =
            CASE
                WHEN [Average] < [Minimum] THEN [Minimum]
                WHEN [Average] > [Maximum] THEN [Maximum]
                ELSE [Average]
            END;

        UPDATE MT
        SET
            MT.[Count] = HA.[Count],
            MT.[Minimum] = HA.[Minimum],
            MT.[Maximum] = HA.[Maximum],
            MT.[Average] = HA.[Average]
        FROM [telemetry].[MetricTrends] AS MT
        INNER JOIN #HourlyAggregates AS HA
            ON HA.[ItemId] = MT.[ItemId]
            AND HA.[HourUtc] = MT.[HourUtc];

        SET @UpdatedCount = @@ROWCOUNT;

        INSERT INTO [telemetry].[MetricTrends]
        (
            [ItemId],
            [HourUtc],
            [Count],
            [Minimum],
            [Maximum],
            [Average]
        )
        SELECT
            HA.[ItemId],
            HA.[HourUtc],
            HA.[Count],
            HA.[Minimum],
            HA.[Maximum],
            HA.[Average]
        FROM #HourlyAggregates AS HA
        WHERE NOT EXISTS
        (
            SELECT 1
            FROM [telemetry].[MetricTrends] AS MT
                WITH (UPDLOCK, HOLDLOCK)
            WHERE MT.[ItemId] = HA.[ItemId]
                AND MT.[HourUtc] = HA.[HourUtc]
        );

        SET @InsertedCount = @@ROWCOUNT;

        COMMIT TRANSACTION;

        SELECT
            @InsertedCount AS [InsertedCount],
            @UpdatedCount AS [UpdatedCount];

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO