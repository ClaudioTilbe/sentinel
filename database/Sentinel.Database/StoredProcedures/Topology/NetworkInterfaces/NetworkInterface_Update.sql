CREATE PROCEDURE [topology].[NetworkInterface_Update]
    @HostId BIGINT,
    @Id BIGINT,
    @Name NVARCHAR(255),
    @InterfaceType INT,
    @InterfaceIndex INT = NULL,
    @Alias NVARCHAR(255) = NULL,
    @Description NVARCHAR(1024) = NULL,
    @MacAddress NVARCHAR(17) = NULL,
    @Mtu INT = NULL,
    @SpeedBps BIGINT = NULL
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

    IF @MacAddress IS NOT NULL
        AND
        (
            LEN(@MacAddress) <> 17
            OR @MacAddress COLLATE Latin1_General_100_BIN2 NOT LIKE
                N'[0-9A-F][0-9A-F]:[0-9A-F][0-9A-F]:[0-9A-F][0-9A-F]:[0-9A-F][0-9A-F]:[0-9A-F][0-9A-F]:[0-9A-F][0-9A-F]'
        )
        THROW 59026, 'Invalid network interface MAC address.', 1;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @IsDiscovered BIT;
    DECLARE @Changed BIT = 0;
    DECLARE @NowUtc DATETIME2(7);

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        --------------------------------------------------------
        -- Lock parent host.
        --------------------------------------------------------

        IF NOT EXISTS
        (
            SELECT 1
            FROM [monitoring].[Hosts] WITH (UPDLOCK, HOLDLOCK)
            WHERE [Id] = @HostId
        )
            THROW 59027, 'Network interface host does not exist.', 1;

        SELECT @IsDiscovered = [IsDiscovered]

        FROM [topology].[NetworkInterfaces]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE
            [Id] = @Id
            AND [HostId] = @HostId;

        IF @IsDiscovered IS NULL
            THROW 59032, 'Network interface does not exist.', 1;

        IF @IsDiscovered = 1
            THROW 59033, 'Discovered network interfaces cannot be updated manually.', 1;

        --------------------------------------------------------
        -- Validate uniqueness.
        --------------------------------------------------------

        IF EXISTS
        (
            SELECT 1
            FROM [topology].[NetworkInterfaces]
            WHERE
                [HostId] = @HostId
                AND [Name] = @Name
                AND [Id] <> @Id
        )
            THROW 59028, 'Network interface name already exists for this host.', 1;

        IF @InterfaceIndex IS NOT NULL
            AND EXISTS
            (
                SELECT 1
                FROM [topology].[NetworkInterfaces]
                WHERE
                    [HostId] = @HostId
                    AND [InterfaceIndex] = @InterfaceIndex
                    AND [Id] <> @Id
            )
            THROW 59029, 'Network interface index already exists for this host.', 1;

        --------------------------------------------------------
        -- Detect meaningful changes.
        --------------------------------------------------------

        IF EXISTS
        (
            SELECT
                CONVERT(VARBINARY(MAX), @Name),
                @InterfaceIndex,
                CONVERT(VARBINARY(MAX), @Alias),
                CONVERT(VARBINARY(MAX), @Description),
                @InterfaceType,
                CONVERT(VARBINARY(MAX), @MacAddress),
                @Mtu,
                @SpeedBps

            EXCEPT

            SELECT
                CONVERT(VARBINARY(MAX), [Name]),
                [InterfaceIndex],
                CONVERT(VARBINARY(MAX), [Alias]),
                CONVERT(VARBINARY(MAX), [Description]),
                [InterfaceType],
                CONVERT(VARBINARY(MAX), [MacAddress]),
                [Mtu],
                [SpeedBps]

            FROM [topology].[NetworkInterfaces]

            WHERE [Id] = @Id
        )
        BEGIN

            SET @NowUtc = SYSUTCDATETIME();

            UPDATE [topology].[NetworkInterfaces]

            SET
                [Name] = @Name,
                [InterfaceIndex] = @InterfaceIndex,
                [Alias] = @Alias,
                [Description] = @Description,
                [InterfaceType] = @InterfaceType,
                [MacAddress] = @MacAddress,
                [Mtu] = @Mtu,
                [SpeedBps] = @SpeedBps,

                [UpdatedAtUtc] =
                    CASE
                        WHEN @NowUtc <
                            COALESCE([UpdatedAtUtc], [CreatedAtUtc])
                        THEN COALESCE([UpdatedAtUtc], [CreatedAtUtc])
                        ELSE @NowUtc
                    END

            WHERE [Id] = @Id;

            SET @Changed = 1;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            @Changed AS [Changed];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO