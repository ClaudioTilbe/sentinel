CREATE PROCEDURE [topology].[NetworkInterface_GetByMacAddress]
    @MacAddress NVARCHAR(17),
    @HostId BIGINT = NULL,
    @IsEnabled BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SET @MacAddress = UPPER(TRIM(@MacAddress));

    IF @MacAddress IS NULL
        OR LEN(@MacAddress) <> 17
        OR @MacAddress COLLATE Latin1_General_100_BIN2 NOT LIKE
            N'[0-9A-F][0-9A-F]:[0-9A-F][0-9A-F]:[0-9A-F][0-9A-F]:[0-9A-F][0-9A-F]:[0-9A-F][0-9A-F]:[0-9A-F][0-9A-F]'
        THROW 59026, 'Invalid network interface MAC address.', 1;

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
        H.[DisplayName] AS [HostDisplayName]

    FROM [topology].[NetworkInterfaces] AS NI

    INNER JOIN [monitoring].[Hosts] AS H
        ON H.[Id] = NI.[HostId]

    WHERE
        NI.[MacAddress] = @MacAddress

        AND
        (
            @HostId IS NULL
            OR NI.[HostId] = @HostId
        )

        AND
        (
            @IsEnabled IS NULL
            OR NI.[IsEnabled] = @IsEnabled
        )

    ORDER BY
        H.[Name],
        NI.[Name],
        NI.[Id];
END;
GO