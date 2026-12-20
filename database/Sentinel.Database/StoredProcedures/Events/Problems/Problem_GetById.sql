CREATE PROCEDURE [events].[Problem_GetById]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        P.[Id],
        P.[TriggerId],
        T.[Name] AS [TriggerName],
        P.[OpeningEventId],
        OE.[Message] AS [OpeningMessage],
        P.[RecoveryEventId],
        RE.[Message] AS [RecoveryMessage],
        P.[StartedAtUtc],
        P.[ResolvedAtUtc],
        P.[Severity],
        P.[IsAcknowledged],

        CAST
        (
            CASE
                WHEN P.[ResolvedAtUtc] IS NOT NULL THEN 1
                ELSE 0
            END
            AS BIT
        ) AS [IsResolved]

    FROM [events].[Problems] AS P

    INNER JOIN [monitoring].[Triggers] AS T
        ON T.[Id] = P.[TriggerId]

    INNER JOIN [events].[MonitoringEvents] AS OE
        ON OE.[TriggerId] = P.[TriggerId]
        AND OE.[Id] = P.[OpeningEventId]

    LEFT JOIN [events].[MonitoringEvents] AS RE
        ON RE.[TriggerId] = P.[TriggerId]
        AND RE.[Id] = P.[RecoveryEventId]

    WHERE P.[Id] = @Id;
END;
GO