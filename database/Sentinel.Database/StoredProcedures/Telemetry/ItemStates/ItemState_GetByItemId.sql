CREATE PROCEDURE [telemetry].[ItemState_GetByItemId]
    @ItemId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [ItemId],
        [LastValue],
        [LastCheckAtUtc],
        [LastSuccessAtUtc],
        [Status],
        [ConsecutiveFailures],
        [LastError]
    FROM [telemetry].[ItemStates]
    WHERE [ItemId] = @ItemId;
END;
GO