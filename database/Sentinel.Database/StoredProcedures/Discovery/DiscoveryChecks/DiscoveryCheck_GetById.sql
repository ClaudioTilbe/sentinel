CREATE PROCEDURE [discovery].[DiscoveryCheck_GetById]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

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

        R.[Name] AS [DiscoveryRuleName],
        CR.[Name] AS [CredentialName],
        CR.[IsEnabled] AS [CredentialIsEnabled]

    FROM [discovery].[DiscoveryChecks] AS C

    INNER JOIN [discovery].[DiscoveryRules] AS R
        ON R.[Id] = C.[DiscoveryRuleId]

    LEFT JOIN [security].[Credentials] AS CR
        ON CR.[Id] = C.[CredentialId]

    WHERE C.[Id] = @Id;
END;
GO