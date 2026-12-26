CREATE PROCEDURE [notifications].[UserMedia_GetEligible]
    @UserId BIGINT,
    @MediaTypeId BIGINT,
    @Severity INT
AS
BEGIN
    SET NOCOUNT ON;

    IF @Severity IS NULL
        OR @Severity NOT IN (1, 2, 3, 4, 5)
        THROW 58017, 'Invalid notification severity.', 1;

    SELECT
        UM.[Id] AS [UserMediaId],
        UM.[UserId],
        UM.[MediaTypeId],
        UM.[Destination],
        UM.[MinimumSeverity],

        M.[Name] AS [MediaTypeName],
        M.[ChannelType],
        M.[MaxAttempts],
        M.[RetryIntervalSeconds],
        M.[TimeoutSeconds]

    FROM [notifications].[UserMedia] AS UM

    INNER JOIN [security].[Users] AS U
        ON U.[Id] = UM.[UserId]

    INNER JOIN [notifications].[MediaTypes] AS M
        ON M.[Id] = UM.[MediaTypeId]

    LEFT JOIN [security].[Credentials] AS C
        ON C.[Id] = M.[CredentialId]

    WHERE
        UM.[UserId] = @UserId

        AND UM.[MediaTypeId] = @MediaTypeId

        AND UM.[IsEnabled] = 1

        AND U.[IsEnabled] = 1

        AND M.[IsEnabled] = 1

        AND UM.[MinimumSeverity] <= @Severity

        AND
        (
            M.[CredentialId] IS NULL
            OR C.[IsEnabled] = 1
        )

    ORDER BY UM.[Id];
END;
GO