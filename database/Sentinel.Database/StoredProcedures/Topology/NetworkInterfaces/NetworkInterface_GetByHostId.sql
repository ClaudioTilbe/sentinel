CREATE PROCEDURE [topology].[NetworkInterface_GetByHostId]
    @HostId BIGINT,
    @InterfaceType INT = NULL,
    @OperationalStatus INT = NULL,
    @IsDiscovered BIT = NULL,
    @IsEnabled BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @InterfaceType IS NOT NULL
        AND @InterfaceType NOT BETWEEN 0 AND 7
        THROW 59021, 'Invalid network interface type.', 1;

    IF @OperationalStatus IS NOT NULL
        AND @OperationalStatus NOT BETWEEN 0 AND 7
        THROW 59030, 'Invalid network interface operational status.', 1;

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

        AND
        (
            @InterfaceType IS NULL
            OR [InterfaceType] = @InterfaceType
        )

        AND
        (
            @OperationalStatus IS NULL
            OR [OperationalStatus] = @OperationalStatus
        )

        AND
        (
            @IsDiscovered IS NULL
            OR [IsDiscovered] = @IsDiscovered
        )

        AND
        (
            @IsEnabled IS NULL
            OR [IsEnabled] = @IsEnabled
        )

    ORDER BY
        CASE WHEN [InterfaceIndex] IS NULL THEN 1 ELSE 0 END,
        [InterfaceIndex],
        [Name],
        [Id];
END;
GO