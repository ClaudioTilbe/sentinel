CREATE PROCEDURE [telemetry].[TriggerState_GetByTriggerId]
    @TriggerId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [TriggerId],
        [Status],
        [LastEvaluationAtUtc],
        [LastChangeAtUtc]
    FROM [telemetry].[TriggerStates]
    WHERE [TriggerId] = @TriggerId;
END;
GO