CREATE PROCEDURE [notifications].[MediaType_GetByName]
    @Name NVARCHAR(128)
AS
BEGIN
    SET NOCOUNT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');

    IF @Name IS NULL
        THROW 58001, 'Media type name is required.', 1;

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

        C.[Name] AS [CredentialName],
        C.[CredentialType],
        C.[IsEnabled] AS [CredentialIsEnabled],

        CAST(
            CASE
                WHEN M.[IsEnabled] = 1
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

    FROM [notifications].[MediaTypes] AS M

    LEFT JOIN [security].[Credentials] AS C
        ON C.[Id] = M.[CredentialId]

    WHERE M.[Name] = @Name;
END;
GO