CREATE PROCEDURE [notifications].[UserMedia_GetById]
    @Id BIGINT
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

        U.[Username],
        U.[DisplayName] AS [UserDisplayName],
        U.[IsEnabled] AS [UserIsEnabled],

        M.[Name] AS [MediaTypeName],
        M.[ChannelType],
        M.[IsEnabled] AS [MediaTypeIsEnabled],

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

    WHERE UM.[Id] = @Id;
END;
GO