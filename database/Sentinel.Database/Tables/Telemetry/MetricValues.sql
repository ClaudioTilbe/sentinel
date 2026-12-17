CREATE TABLE [telemetry].[MetricValues]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [ItemId] BIGINT NOT NULL,
    [TimestampUtc] DATETIME2(7) NOT NULL,
    [Value] FLOAT(53) NOT NULL,

    CONSTRAINT [PK_MetricValues]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [FK_MetricValues_Items]
        FOREIGN KEY ([ItemId])
        REFERENCES [monitoring].[Items] ([Id])
);
GO

CREATE NONCLUSTERED INDEX [IX_MetricValues_ItemId_TimestampUtc]
    ON [telemetry].[MetricValues]
    (
        [ItemId],
        [TimestampUtc] DESC
    )
    INCLUDE ([Value]);
GO