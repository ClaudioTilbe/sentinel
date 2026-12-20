CREATE PROCEDURE [events].[Event_GetByTriggerId]
    @TriggerId BIGINT,
    @EventType INT = NULL,
    @Count INT = 100
AS
BEGIN
    SET NOCOUNT ON;

    IF @TriggerId IS NULL
        THROW 52025, 'Trigger identifier is required.', 1;

    IF @EventType IS NOT NULL
        AND @EventType NOT IN (1, 2)
        THROW 53003, 'Invalid event type.', 1;

    IF @Count IS NULL
        OR @Count NOT BETWEEN 1 AND 1000
        THROW 53006, 'Event count must be between 1 and 1000.', 1;

    SELECT TOP (@Count)
        ME.[Id],
        ME.[TriggerId],
        ME.[Type],
        ME.[OccurredAtUtc],
        ME.[Message]
    FROM [events].[MonitoringEvents] AS ME
    WHERE ME.[TriggerId] = @TriggerId
        AND
        (
            @EventType IS NULL
            OR ME.[Type] = @EventType
        )
    ORDER BY
        ME.[OccurredAtUtc] DESC,
        ME.[Id] DESC;
END;
GO