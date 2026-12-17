CREATE TABLE [telemetry].[MetricTrends]
(
    [ItemId] BIGINT NOT NULL,
    [HourUtc] DATETIME2(7) NOT NULL,
    [Count] BIGINT NOT NULL,
    [Minimum] FLOAT(53) NOT NULL,
    [Maximum] FLOAT(53) NOT NULL,
    [Average] FLOAT(53) NOT NULL,

    CONSTRAINT [PK_MetricTrends]
        PRIMARY KEY CLUSTERED ([ItemId], [HourUtc]),

    CONSTRAINT [FK_MetricTrends_Items]
        FOREIGN KEY ([ItemId])
        REFERENCES [monitoring].[Items] ([Id]),

    CONSTRAINT [CK_MetricTrends_Count]
        CHECK ([Count] > 0),

    CONSTRAINT [CK_MetricTrends_MinimumMaximum]
        CHECK ([Minimum] <= [Maximum]),

    CONSTRAINT [CK_MetricTrends_Average]
        CHECK (
            [Average] >= [Minimum]
            AND [Average] <= [Maximum]
        ),

    CONSTRAINT [CK_MetricTrends_HourUtc]
        CHECK (
            DATEPART(MINUTE, [HourUtc]) = 0
            AND DATEPART(SECOND, [HourUtc]) = 0
            AND DATEPART(NANOSECOND, [HourUtc]) = 0
        )
);
GO