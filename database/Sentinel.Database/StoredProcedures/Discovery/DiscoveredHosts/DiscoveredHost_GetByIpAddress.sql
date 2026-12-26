CREATE PROCEDURE [discovery].[DiscoveredHost_GetByIpAddress]
    @DiscoveryRuleId BIGINT,
    @IpAddress NVARCHAR(45)
AS
BEGIN
    SET NOCOUNT ON;

    SET @IpAddress = NULLIF(TRIM(@IpAddress), N'');

    IF @IpAddress IS NULL
        THROW 57036, 'IP address is required.', 1;

    SELECT
        [Id],
        [DiscoveryRuleId],
        [HostId],
        [IpAddress],
        [DnsName],
        [MacAddress],
        [SystemName],
        [SystemDescription],
        [Status],
        [ConsecutiveFailures],
        [FirstSeenAtUtc],
        [LastSeenAtUtc],
        [LastCheckedAtUtc],
        [LastStatusChangeAtUtc],
        [ImportedAtUtc]

    FROM [discovery].[DiscoveredHosts]

    WHERE
        [DiscoveryRuleId] = @DiscoveryRuleId
        AND [IpAddress] = @IpAddress;
END;
GO