CREATE PROCEDURE [notifications].[MediaType_GetEnabled]
    @ChannelType INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @ChannelType IS NOT NULL
        AND @ChannelType NOT IN (1, 2, 3, 4, 5, 6)
        THROW 58002, 'Invalid notification channel type.', 1;

    SELECT
        M.[Id],
        M.[CredentialId],
        M.[Name],
        M.[Description],
        M.[ChannelType],
        M.[ParametersJson],
        M.[MaxAttempts],
        M.[RetryIntervalSeconds],
        M.[TimeoutSeconds],
        M.[IsEnabled],
        M.[CreatedAtUtc],
        M.[UpdatedAtUtc],

        C.[CredentialType]

    FROM [notifications].[MediaTypes] AS M

    LEFT JOIN [security].[Credentials] AS C
        ON C.[Id] = M.[CredentialId]

    WHERE
        M.[IsEnabled] = 1

        AND
        (
            M.[CredentialId] IS NULL
            OR C.[IsEnabled] = 1
        )

        AND
        (
            @ChannelType IS NULL
            OR M.[ChannelType] = @ChannelType
        )

    ORDER BY
        M.[ChannelType],
        M.[Id];
END;
GO