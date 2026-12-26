CREATE PROCEDURE [topology].[MapLink_GetByMapId]
    @NetworkMapId BIGINT,
    @LinkType INT = NULL,
    @IsVisible BIT = NULL,
    @IsDiscovered BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @LinkType IS NOT NULL
        AND @LinkType NOT BETWEEN 1 AND 6
        THROW 59066, 'Invalid map link type.', 1;

    SELECT
        ML.[Id],
        ML.[NetworkMapId],
        ML.[SourceNodeId],
        ML.[TargetNodeId],
        ML.[SourceNetworkInterfaceId],
        ML.[TargetNetworkInterfaceId],
        ML.[TriggerId],
        ML.[Label],
        ML.[LinkType],
        ML.[LineStyle],
        ML.[LineWidth],
        ML.[LineColor],
        ML.[ProblemColor],
        ML.[CapacityBps],
        ML.[StyleJson],
        ML.[IsDiscovered],
        ML.[IsVisible],
        ML.[CreatedAtUtc],
        ML.[UpdatedAtUtc],
        ML.[RowVersion],

        SN.[Label] AS [SourceNodeLabel],
        SN.[HostId] AS [SourceHostId],

        TN.[Label] AS [TargetNodeLabel],
        TN.[HostId] AS [TargetHostId],

        SI.[Name] AS [SourceInterfaceName],
        SI.[AdministrativeStatus] AS [SourceAdministrativeStatus],
        SI.[OperationalStatus] AS [SourceOperationalStatus],
        SI.[SpeedBps] AS [SourceInterfaceSpeedBps],
        SI.[IsEnabled] AS [SourceInterfaceIsEnabled],

        TI.[Name] AS [TargetInterfaceName],
        TI.[AdministrativeStatus] AS [TargetAdministrativeStatus],
        TI.[OperationalStatus] AS [TargetOperationalStatus],
        TI.[SpeedBps] AS [TargetInterfaceSpeedBps],
        TI.[IsEnabled] AS [TargetInterfaceIsEnabled],

        T.[Name] AS [TriggerName],
        T.[Severity] AS [TriggerSeverity],
        T.[IsEnabled] AS [TriggerIsEnabled],

        TS.[Status] AS [TriggerStatus],

        CAST
        (
            CASE
                WHEN ML.[IsVisible] = 1
                    AND SN.[IsVisible] = 1
                    AND TN.[IsVisible] = 1
                THEN 1
                ELSE 0
            END AS BIT
        ) AS [IsEffectivelyVisible]

    FROM [topology].[MapLinks] AS ML

    INNER JOIN [topology].[MapNodes] AS SN
        ON SN.[Id] = ML.[SourceNodeId]
        AND SN.[NetworkMapId] = ML.[NetworkMapId]

    INNER JOIN [topology].[MapNodes] AS TN
        ON TN.[Id] = ML.[TargetNodeId]
        AND TN.[NetworkMapId] = ML.[NetworkMapId]

    LEFT JOIN [topology].[NetworkInterfaces] AS SI
        ON SI.[Id] = ML.[SourceNetworkInterfaceId]

    LEFT JOIN [topology].[NetworkInterfaces] AS TI
        ON TI.[Id] = ML.[TargetNetworkInterfaceId]

    LEFT JOIN [monitoring].[Triggers] AS T
        ON T.[Id] = ML.[TriggerId]

    LEFT JOIN [telemetry].[TriggerStates] AS TS
        ON TS.[TriggerId] = ML.[TriggerId]

    WHERE
        ML.[NetworkMapId] = @NetworkMapId

        AND
        (
            @LinkType IS NULL
            OR ML.[LinkType] = @LinkType
        )

        AND
        (
            @IsVisible IS NULL
            OR ML.[IsVisible] = @IsVisible
        )

        AND
        (
            @IsDiscovered IS NULL
            OR ML.[IsDiscovered] = @IsDiscovered
        )

    ORDER BY ML.[Id];
END;
GO