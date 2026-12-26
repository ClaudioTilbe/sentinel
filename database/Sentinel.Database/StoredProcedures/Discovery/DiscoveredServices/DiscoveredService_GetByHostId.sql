CREATE PROCEDURE [discovery].[DiscoveredService_GetByHostId]
    @DiscoveredHostId BIGINT,
    @Status INT = NULL,
    @IsCheckEnabled BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @Status IS NOT NULL
        AND @Status NOT IN (0, 1, 2)
        THROW 57048, 'Invalid discovered service status.', 1;

    SELECT
        S.[Id],
        S.[DiscoveryRuleId],
        S.[DiscoveredHostId],
        S.[DiscoveryCheckId],
        S.[ServiceName],
        S.[ServiceValue],
        S.[Status],
        S.[ConsecutiveFailures],
        S.[FirstSeenAtUtc],
        S.[LastSeenAtUtc],
        S.[LastCheckedAtUtc],
        S.[LastStatusChangeAtUtc],
        S.[LastError],

        C.[Name] AS [DiscoveryCheckName],
        C.[CheckType],
        C.[Port],
        C.[IsEnabled] AS [DiscoveryCheckIsEnabled]

    FROM [discovery].[DiscoveredServices] AS S

    INNER JOIN [discovery].[DiscoveryChecks] AS C
        ON C.[DiscoveryRuleId] = S.[DiscoveryRuleId]
        AND C.[Id] = S.[DiscoveryCheckId]

    WHERE
        S.[DiscoveredHostId] = @DiscoveredHostId

        AND
        (
            @Status IS NULL
            OR S.[Status] = @Status
        )

        AND
        (
            @IsCheckEnabled IS NULL
            OR C.[IsEnabled] = @IsCheckEnabled
        )

    ORDER BY
        C.[CheckType],
        C.[Port],
        S.[Id];
END;
GO