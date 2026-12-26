CREATE PROCEDURE [notifications].[ActionOperation_GetByActionId]
    @ActionId BIGINT,
    @IsEnabled BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        AO.[Id],
        AO.[ActionId],
        AO.[MediaTypeId],
        AO.[UserId],
        AO.[Destination],
        AO.[SubjectTemplate],
        AO.[MessageTemplate],
        AO.[ExecutionOrder],
        AO.[DelaySeconds],
        AO.[IsEnabled],

        A.[Name] AS [ActionName],
        A.[IsEnabled] AS [ActionIsEnabled],

        MT.[Name] AS [MediaTypeName],
        MT.[ChannelType],
        MT.[IsEnabled] AS [MediaTypeIsEnabled],

        U.[Username],
        U.[DisplayName] AS [UserDisplayName],
        U.[IsEnabled] AS [UserIsEnabled],

        (
            SELECT COUNT_BIG(*)

            FROM [notifications].[Alerts] AS AL

            WHERE AL.[ActionOperationId] = AO.[Id]

        ) AS [AlertCount]

    FROM [notifications].[ActionOperations] AS AO

    INNER JOIN [notifications].[Actions] AS A
        ON A.[Id] = AO.[ActionId]

    INNER JOIN [notifications].[MediaTypes] AS MT
        ON MT.[Id] = AO.[MediaTypeId]

    LEFT JOIN [security].[Users] AS U
        ON U.[Id] = AO.[UserId]

    WHERE
        AO.[ActionId] = @ActionId

        AND
        (
            @IsEnabled IS NULL
            OR AO.[IsEnabled] = @IsEnabled
        )

    ORDER BY AO.[ExecutionOrder], AO.[Id];
END;
GO