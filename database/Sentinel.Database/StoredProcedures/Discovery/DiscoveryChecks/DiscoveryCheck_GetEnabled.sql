CREATE PROCEDURE [discovery].[DiscoveryCheck_GetEnabled]
    @DiscoveryRuleId BIGINT,
    @ExecutionStartedAtUtc DATETIME2(7),
    @SourceProxyId BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @ExecutionStartedAtUtc IS NULL
        THROW 57017, 'Execution start timestamp is required.', 1;

    SELECT
        C.[Id],
        C.[DiscoveryRuleId],
        C.[CredentialId],
        C.[Name],
        C.[CheckType],
        C.[Port],
        C.[ParametersJson],
        C.[TimeoutSeconds],
        C.[IsEnabled],

        CR.[CredentialType],
        CR.[IsEnabled] AS [CredentialIsEnabled]

    FROM [discovery].[DiscoveryChecks] AS C

    INNER JOIN [discovery].[DiscoveryRules] AS R
        ON R.[Id] = C.[DiscoveryRuleId]

    LEFT JOIN [security].[Credentials] AS CR
        ON CR.[Id] = C.[CredentialId]

    WHERE
        C.[DiscoveryRuleId] = @DiscoveryRuleId
        AND C.[IsEnabled] = 1

        AND R.[Status] = 1

        AND R.[LastExecutionStartedAtUtc] =
            @ExecutionStartedAtUtc

        AND
        (
            (
                R.[ProxyId] IS NULL
                AND @SourceProxyId IS NULL
            )
            OR R.[ProxyId] = @SourceProxyId
        )

    ORDER BY C.[Id];
END;
GO