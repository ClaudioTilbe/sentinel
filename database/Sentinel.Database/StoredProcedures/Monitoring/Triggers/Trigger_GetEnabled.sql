CREATE PROCEDURE [monitoring].[Trigger_GetEnabled]
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [T].[Id],
        [T].[HostId],
        [T].[TemplateId],
        [T].[TemplateTriggerId],
        [T].[Name],
        [T].[Severity],
        [T].[Operator],
        [T].[Aggregation],
        [T].[Threshold],
        [T].[RecoveryThreshold],
        [T].[EvaluationWindowSeconds],
        [T].[IsEnabled],

        [TS].[Status],
        [TS].[LastEvaluationAtUtc],
        [TS].[LastChangeAtUtc]

    FROM [monitoring].[Triggers] AS [T]

    LEFT JOIN [monitoring].[Hosts] AS [H]
        ON [H].[Id] = [T].[HostId]

    LEFT JOIN [telemetry].[TriggerStates] AS [TS]
        ON [TS].[TriggerId] = [T].[Id]

    WHERE [T].[IsEnabled] = 1

        AND
        (
            [T].[HostId] IS NULL
            OR [H].[IsEnabled] = 1
        )

        AND EXISTS
        (
            SELECT 1
            FROM [monitoring].[TriggerItems] AS [TI]
            WHERE [TI].[TriggerId] = [T].[Id]
        )

        AND NOT EXISTS
        (
            SELECT 1
            FROM [monitoring].[TriggerItems] AS [TI]

            INNER JOIN [monitoring].[Items] AS [I]
                ON [I].[Id] = [TI].[ItemId]

            INNER JOIN [monitoring].[Hosts] AS [IH]
                ON [IH].[Id] = [I].[HostId]

            WHERE [TI].[TriggerId] = [T].[Id]

                AND
                (
                    [I].[IsEnabled] = 0

                    OR [IH].[IsEnabled] = 0

                    OR [I].[ValueType] = 4

                    OR
                    (
                        [T].[HostId] IS NOT NULL
                        AND [I].[HostId] <> [T].[HostId]
                    )

                    OR
                    (
                        [T].[TemplateId] IS NOT NULL
                        AND
                        (
                            [I].[TemplateId] IS NULL
                            OR [I].[TemplateId] <> [T].[TemplateId]
                        )
                    )
                )
        )

    ORDER BY [T].[Id];
END;
GO