CREATE PROCEDURE [notifications].[ActionCondition_GetByActionId]
    @ActionId BIGINT,
    @ConditionType INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @ConditionType IS NOT NULL
        AND @ConditionType NOT IN (1, 2, 3, 4, 5)
        THROW 58029, 'Invalid action condition type.', 1;

    SELECT
        AC.[Id],
        AC.[ActionId],
        AC.[ConditionType],
        AC.[Operator],
        AC.[SeverityValue],
        AC.[HostId],
        AC.[HostGroupId],
        AC.[TriggerId],
        AC.[TextValue],

        A.[Name] AS [ActionName],
        A.[IsEnabled] AS [ActionIsEnabled],

        H.[Name] AS [HostName],
        H.[DisplayName] AS [HostDisplayName],
        H.[IsEnabled] AS [HostIsEnabled],

        HG.[Name] AS [HostGroupName],

        T.[Name] AS [TriggerName],
        T.[IsEnabled] AS [TriggerIsEnabled]

    FROM [notifications].[ActionConditions] AS AC

    INNER JOIN [notifications].[Actions] AS A
        ON A.[Id] = AC.[ActionId]

    LEFT JOIN [monitoring].[Hosts] AS H
        ON H.[Id] = AC.[HostId]

    LEFT JOIN [monitoring].[HostGroups] AS HG
        ON HG.[Id] = AC.[HostGroupId]

    LEFT JOIN [monitoring].[Triggers] AS T
        ON T.[Id] = AC.[TriggerId]

    WHERE
        AC.[ActionId] = @ActionId

        AND
        (
            @ConditionType IS NULL
            OR AC.[ConditionType] = @ConditionType
        )

    ORDER BY AC.[Id];
END;
GO