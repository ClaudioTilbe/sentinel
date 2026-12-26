CREATE PROCEDURE [topology].[NetworkInterface_GetByIndex]
    @HostId BIGINT,
    @InterfaceIndex INT
AS
BEGIN
    SET NOCOUNT ON;

    IF @InterfaceIndex IS NULL OR @InterfaceIndex <= 0
        THROW 59022, 'Invalid network interface index.', 1;

    SELECT
        [Id],
        [HostId],
        [InterfaceIndex],
        [Name],
        [Alias],
        [Description],
        [InterfaceType],
        [MacAddress],
        [Mtu],
        [SpeedBps],
        [AdministrativeStatus],
        [OperationalStatus],
        [IsDiscovered],
        [IsEnabled],
        [LastSeenAtUtc],
        [LastStatusChangeAtUtc],
        [CreatedAtUtc],
        [UpdatedAtUtc]

    FROM [topology].[NetworkInterfaces]

    WHERE
        [HostId] = @HostId
        AND [InterfaceIndex] = @InterfaceIndex;
END;
GO