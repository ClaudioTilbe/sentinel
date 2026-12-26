CREATE PROCEDURE [topology].[NetworkInterface_GetByName]
    @HostId BIGINT,
    @Name NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;

    SET @Name = TRIM(@Name);

    IF @Name IS NULL OR LEN(@Name) = 0
        THROW 59020, 'Network interface name is required.', 1;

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
        AND [Name] = @Name;
END;
GO