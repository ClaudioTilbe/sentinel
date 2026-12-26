CREATE PROCEDURE [topology].[NetworkInterface_GetById]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        NI.[Id],
        NI.[HostId],
        NI.[InterfaceIndex],
        NI.[Name],
        NI.[Alias],
        NI.[Description],
        NI.[InterfaceType],
        NI.[MacAddress],
        NI.[Mtu],
        NI.[SpeedBps],
        NI.[AdministrativeStatus],
        NI.[OperationalStatus],
        NI.[IsDiscovered],
        NI.[IsEnabled],
        NI.[LastSeenAtUtc],
        NI.[LastStatusChangeAtUtc],
        NI.[CreatedAtUtc],
        NI.[UpdatedAtUtc],

        H.[Name] AS [HostName],
        H.[DisplayName] AS [HostDisplayName],
        H.[IsEnabled] AS [HostIsEnabled]

    FROM [topology].[NetworkInterfaces] AS NI

    INNER JOIN [monitoring].[Hosts] AS H
        ON H.[Id] = NI.[HostId]

    WHERE NI.[Id] = @Id;
END;
GO