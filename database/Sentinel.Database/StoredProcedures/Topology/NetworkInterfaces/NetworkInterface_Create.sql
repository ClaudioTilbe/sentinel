CREATE PROCEDURE [topology].[NetworkInterface_Create]
    @HostId BIGINT,
    @Name NVARCHAR(255),
    @InterfaceType INT = 0,
    @InterfaceIndex INT = NULL,
    @Alias NVARCHAR(255) = NULL,
    @Description NVARCHAR(1024) = NULL,
    @MacAddress NVARCHAR(17) = NULL,
    @Mtu INT = NULL,
    @SpeedBps BIGINT = NULL,
    @IsEnabled BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = TRIM(@Name);
    SET @MacAddress = NULLIF(UPPER(TRIM(@MacAddress)), N'');

    IF @Name IS NULL OR LEN(@Name) = 0
        THROW 59020, 'Network interface name is required.', 1;

    IF @InterfaceType IS NULL OR @InterfaceType NOT BETWEEN 0 AND 7
        THROW 59021, 'Invalid network interface type.', 1;

    IF @InterfaceIndex IS NOT NULL AND @InterfaceIndex <= 0
        THROW 59022, 'Invalid network interface index.', 1;

    IF @Mtu IS NOT NULL AND @Mtu <= 0
        THROW 59023, 'Invalid network interface MTU.', 1;

    IF @SpeedBps IS NOT NULL AND @SpeedBps < 0
        THROW 59024, 'Invalid network interface speed.', 1;

    IF @IsEnabled IS NULL
        THROW 59025, 'Network interface enabled flag is required.', 1;

    IF @MacAddress IS NOT NULL
        AND
        (
            LEN(@MacAddress) <> 17
            OR @MacAddress COLLATE Latin1_General_100_BIN2 NOT LIKE
                N'[0-9A-F][0-9A-F]:[0-9A-F][0-9A-F]:[0-9A-F][0-9A-F]:[0-9A-F][0-9A-F]:[0-9A-F][0-9A-F]:[0-9A-F][0-9A-F]'
        )
        THROW 59026, 'Invalid network interface MAC address.', 1;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @Id BIGINT;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        IF NOT EXISTS
        (
            SELECT 1
            FROM [monitoring].[Hosts] WITH (UPDLOCK, HOLDLOCK)
            WHERE [Id] = @HostId
        )
            THROW 59027, 'Network interface host does not exist.', 1;

        IF EXISTS
        (
            SELECT 1
            FROM [topology].[NetworkInterfaces]
            WHERE [HostId] = @HostId
                AND [Name] = @Name
        )
            THROW 59028, 'Network interface name already exists for this host.', 1;

        IF @InterfaceIndex IS NOT NULL
            AND EXISTS
            (
                SELECT 1
                FROM [topology].[NetworkInterfaces]
                WHERE [HostId] = @HostId
                    AND [InterfaceIndex] = @InterfaceIndex
            )
            THROW 59029, 'Network interface index already exists for this host.', 1;

        INSERT INTO [topology].[NetworkInterfaces]
        (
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
            [IsEnabled]
        )
        VALUES
        (
            @HostId,
            @InterfaceIndex,
            @Name,
            @Alias,
            @Description,
            @InterfaceType,
            @MacAddress,
            @Mtu,
            @SpeedBps,
            0,
            0,
            0,
            @IsEnabled
        );

        SET @Id = CONVERT(BIGINT, SCOPE_IDENTITY());

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT @Id AS [Id];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO