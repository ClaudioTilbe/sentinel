CREATE PROCEDURE [notifications].[ActionOperation_GetEnabled]
    @ActionId BIGINT,
    @Severity INT
AS
BEGIN
    SET NOCOUNT ON;

    IF @Severity IS NULL
        OR @Severity NOT IN (1, 2, 3, 4, 5)
        THROW 58032, 'Invalid action condition severity.', 1;

    ;WITH [EnabledOperations] AS
    (
        SELECT
            AO.[Id] AS [ActionOperationId],
            AO.[ActionId],
            AO.[MediaTypeId],
            AO.[UserId],
            AO.[Destination],
            AO.[SubjectTemplate],
            AO.[MessageTemplate],
            AO.[ExecutionOrder],
            AO.[DelaySeconds],

            MT.[ChannelType],
            MT.[CredentialId],
            MT.[MaxAttempts],
            MT.[RetryIntervalSeconds],
            MT.[TimeoutSeconds]

        FROM [notifications].[ActionOperations] AS AO

        INNER JOIN [notifications].[Actions] AS A
            ON A.[Id] = AO.[ActionId]

        INNER JOIN [notifications].[MediaTypes] AS MT
            ON MT.[Id] = AO.[MediaTypeId]

        LEFT JOIN [security].[Credentials] AS C
            ON C.[Id] = MT.[CredentialId]

        WHERE
            AO.[ActionId] = @ActionId

            AND A.[IsEnabled] = 1
            AND AO.[IsEnabled] = 1
            AND MT.[IsEnabled] = 1

            AND
            (
                MT.[CredentialId] IS NULL
                OR C.[IsEnabled] = 1
            )
    )

    ------------------------------------------------------------
    -- Direct destinations.
    ------------------------------------------------------------

    SELECT
        EO.[ActionOperationId],
        EO.[ActionId],
        EO.[MediaTypeId],
        EO.[UserId],

        CAST(NULL AS BIGINT) AS [UserMediaId],

        EO.[Destination],
        EO.[SubjectTemplate],
        EO.[MessageTemplate],
        EO.[ExecutionOrder],
        EO.[DelaySeconds],
        EO.[ChannelType],
        EO.[CredentialId],
        EO.[MaxAttempts],
        EO.[RetryIntervalSeconds],
        EO.[TimeoutSeconds]

    FROM [EnabledOperations] AS EO

    WHERE EO.[UserId] IS NULL

    UNION ALL

    ------------------------------------------------------------
    -- User-based destinations.
    ------------------------------------------------------------

    SELECT
        EO.[ActionOperationId],
        EO.[ActionId],
        EO.[MediaTypeId],
        EO.[UserId],

        UM.[Id] AS [UserMediaId],

        UM.[Destination],
        EO.[SubjectTemplate],
        EO.[MessageTemplate],
        EO.[ExecutionOrder],
        EO.[DelaySeconds],
        EO.[ChannelType],
        EO.[CredentialId],
        EO.[MaxAttempts],
        EO.[RetryIntervalSeconds],
        EO.[TimeoutSeconds]

    FROM [EnabledOperations] AS EO

    INNER JOIN [security].[Users] AS U
        ON U.[Id] = EO.[UserId]

    INNER JOIN [notifications].[UserMedia] AS UM
        ON UM.[UserId] = EO.[UserId]
        AND UM.[MediaTypeId] = EO.[MediaTypeId]

    WHERE
        U.[IsEnabled] = 1
        AND UM.[IsEnabled] = 1
        AND UM.[MinimumSeverity] <= @Severity

    ORDER BY
        [ExecutionOrder],
        [ActionOperationId],
        [UserMediaId];
END;
GO