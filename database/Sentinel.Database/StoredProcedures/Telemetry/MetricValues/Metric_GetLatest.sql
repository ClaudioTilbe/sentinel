CREATE PROCEDURE [telemetry].[Metric_GetLatest]
    @ItemId BIGINT,
    @Count INT = 1
AS
BEGIN
    SET NOCOUNT ON;

    IF @ItemId IS NULL
        THROW 52001, 'Item identifier is required.', 1;

    IF @Count IS NULL OR @Count NOT BETWEEN 1 AND 10000
        THROW 52015, 'Metric count must be between 1 and 10000.', 1;

    SELECT TOP (@Count)
        [Id],
        [ItemId],
        [TimestampUtc],
        [Value]
    FROM [telemetry].[MetricValues]
    WHERE [ItemId] = @ItemId
    ORDER BY
        [TimestampUtc] DESC,
        [Id] DESC;
END;
GO