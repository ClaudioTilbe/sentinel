CREATE PROCEDURE [events].[Event_GetById]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        ME.[Id],
        ME.[TriggerId],
        ME.[Type],
        ME.[OccurredAtUtc],
        ME.[Message]
    FROM [events].[MonitoringEvents] AS ME
    WHERE ME.[Id] = @Id;
END;
GO