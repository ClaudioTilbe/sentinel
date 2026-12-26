CREATE PROCEDURE [notifications].[UserMedia_GetByUserId]
    @UserId BIGINT,
    @MediaTypeId BIGINT = NULL,
    @IsEnabled BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        UM.[Id],
        UM.[UserId],
        UM.[MediaTypeId],
        UM.[Destination],
        UM.[MinimumSeverity],
        UM.[IsEnabled],
        UM.[CreatedAtUtc],

        M.[Name] AS [MediaTypeName],
        M.[ChannelType],
        M.[IsEnabled] AS [MediaTypeIsEnabled],

        U.[IsEnabled] AS [UserIsEnabled],

        C.[IsEnabled] AS [CredentialIsEnabled],

        CAST(
            CASE
                WHEN UM.[IsEnabled] = 1
                    AND U.[IsEnabled] = 1
                    AND M.[IsEnabled] = 1
                    AND
                    (
                        M.[CredentialId] IS NULL
                        OR C.[IsEnabled] = 1
                    )
                THEN 1
                ELSE 0
            END
            AS BIT
        ) AS [IsOperationallyEnabled]

    FROM [notifications].[UserMedia] AS UM

    INNER JOIN [security].[Users] AS U
        ON U.[Id] = UM.[UserId]

    INNER JOIN [notifications].[MediaTypes] AS M
        ON M.[Id] = UM.[MediaTypeId]

    LEFT JOIN [security].[Credentials] AS C
        ON C.[Id] = M.[CredentialId]

    WHERE
        UM.[UserId] = @UserId

        AND
        (
            @MediaTypeId IS NULL
            OR UM.[MediaTypeId] = @MediaTypeId
        )

        AND
        (
            @IsEnabled IS NULL
            OR UM.[IsEnabled] = @IsEnabled
        )

    ORDER BY
        M.[ChannelType],
        M.[Name],
        UM.[Id];
END;
GO