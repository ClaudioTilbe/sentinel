CREATE PROCEDURE [topology].[NetworkInterface_UpsertDiscovered]
    @HostId BIGINT,
    @InterfaceIndex INT,
    @Name NVARCHAR(255),
    @InterfaceType INT,
    @AdministrativeStatus INT,
    @OperationalStatus INT,
    @ObservedAtUtc DATETIME2(7),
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

    IF @InterfaceIndex IS NULL OR @InterfaceIndex <= 0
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

    IF @OperationalStatus IS NULL
        OR @OperationalStatus NOT BETWEEN 0 AND 7
        THROW 59030, 'Invalid network interface operational status.', 1;

    IF @AdministrativeStatus IS NULL
        OR @AdministrativeStatus NOT BETWEEN 0 AND 3
        THROW 59031, 'Invalid network interface administrative status.', 1;

    IF @ObservedAtUtc IS NULL
        OR @ObservedAtUtc > SYSUTCDATETIME()
        THROW 59034, 'Invalid network interface observation timestamp.', 1;

    DECLARE @OwnTransaction BIT = 0;

    DECLARE @Id BIGINT;
    DECLARE @NameId BIGINT;
    DECLARE @ExistingName NVARCHAR(255);
    DECLARE @ExistingMacAddress NVARCHAR(17);
    DECLARE @IsDiscovered BIT;
    DECLARE @LastSeenAtUtc DATETIME2(7);

    DECLARE @PreviousAdministrativeStatus INT;
    DECLARE @PreviousOperationalStatus INT;

    DECLARE @CurrentAdministrativeStatus INT;
    DECLARE @CurrentOperationalStatus INT;

    DECLARE @Applied BIT = 0;
    DECLARE @Created BIT = 0;
    DECLARE @StateChanged BIT = 0;

    DECLARE @NowUtc DATETIME2(7);

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        --------------------------------------------------------
        -- Lock and validate parent host.
        --------------------------------------------------------

        IF NOT EXISTS
        (
            SELECT 1

            FROM [monitoring].[Hosts]
                WITH (UPDLOCK, HOLDLOCK)

            WHERE
                [Id] = @HostId
                AND [IsEnabled] = 1
        )
            THROW 59035, 'Network interface discovery host is unavailable.', 1;

        --------------------------------------------------------
        -- Locate interface by discovery identity.
        --------------------------------------------------------

        SELECT
            @Id = [Id],
            @ExistingName = [Name],
            @ExistingMacAddress = [MacAddress],
            @IsDiscovered = [IsDiscovered],
            @LastSeenAtUtc = [LastSeenAtUtc],
            @PreviousAdministrativeStatus = [AdministrativeStatus],
            @PreviousOperationalStatus = [OperationalStatus]

        FROM [topology].[NetworkInterfaces]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE
            [HostId] = @HostId
            AND [InterfaceIndex] = @InterfaceIndex;

        SET @CurrentAdministrativeStatus =
            @PreviousAdministrativeStatus;

        SET @CurrentOperationalStatus =
            @PreviousOperationalStatus;

        --------------------------------------------------------
        -- Ignore stale or repeated observations.
        --------------------------------------------------------

        IF @Id IS NOT NULL
            AND @LastSeenAtUtc IS NOT NULL
            AND @ObservedAtUtc <= @LastSeenAtUtc
        BEGIN

            IF @OwnTransaction = 1
                COMMIT TRANSACTION;

            SELECT
                @Id AS [Id],
                @Applied AS [Applied],
                @Created AS [Created],
                @StateChanged AS [StateChanged],
                @PreviousAdministrativeStatus AS [PreviousAdministrativeStatus],
                @CurrentAdministrativeStatus AS [CurrentAdministrativeStatus],
                @PreviousOperationalStatus AS [PreviousOperationalStatus],
                @CurrentOperationalStatus AS [CurrentOperationalStatus];

            RETURN;

        END;

        --------------------------------------------------------
        -- Check name identity.
        --------------------------------------------------------

        SELECT @NameId = [Id]

        FROM [topology].[NetworkInterfaces]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE
            [HostId] = @HostId
            AND [Name] = @Name;

        IF @NameId IS NOT NULL
            AND
            (
                @Id IS NULL
                OR @NameId <> @Id
            )
            THROW 59036, 'Discovered network interface identity conflict.', 1;

        --------------------------------------------------------
        -- Insert new discovered interface.
        --------------------------------------------------------

        IF @Id IS NULL
        BEGIN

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
                [IsEnabled],
                [LastSeenAtUtc],
                [LastStatusChangeAtUtc]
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
                @AdministrativeStatus,
                @OperationalStatus,
                1,
                1,
                @ObservedAtUtc,
                @ObservedAtUtc
            );

            SET @Id = CONVERT(BIGINT, SCOPE_IDENTITY());

            SET @Applied = 1;
            SET @Created = 1;

            SET @CurrentAdministrativeStatus =
                @AdministrativeStatus;

            SET @CurrentOperationalStatus =
                @OperationalStatus;

        END
        ELSE
        BEGIN

            ----------------------------------------------------
            -- Protect manually registered interfaces.
            ----------------------------------------------------

            IF @IsDiscovered = 0
                THROW 59037, 'Discovery cannot overwrite a manual network interface.', 1;

            ----------------------------------------------------
            -- Reject ambiguous interface identity changes.
            ----------------------------------------------------

            IF @ExistingName <> @Name
                OR
                (
                    @ExistingMacAddress IS NOT NULL
                    AND @MacAddress IS NOT NULL
                    AND @ExistingMacAddress <> @MacAddress
                )
                THROW 59036, 'Discovered network interface identity conflict.', 1;

            ----------------------------------------------------
            -- Detect administrative or operational transition.
            ----------------------------------------------------

            IF @PreviousAdministrativeStatus <> @AdministrativeStatus
                OR @PreviousOperationalStatus <> @OperationalStatus
                SET @StateChanged = 1;

            SET @NowUtc = SYSUTCDATETIME();

            ----------------------------------------------------
            -- Update discovered interface.
            ----------------------------------------------------

            UPDATE [topology].[NetworkInterfaces]

            SET
                [Name] = @Name,
                [Alias] = @Alias,
                [Description] = @Description,
                [InterfaceType] = @InterfaceType,

                [MacAddress] =
                    COALESCE(@MacAddress, [MacAddress]),

                [Mtu] = @Mtu,
                [SpeedBps] = @SpeedBps,
                [AdministrativeStatus] = @AdministrativeStatus,
                [OperationalStatus] = @OperationalStatus,
                [LastSeenAtUtc] = @ObservedAtUtc,

                [LastStatusChangeAtUtc] =
                    CASE
                        WHEN @StateChanged = 1
                        THEN @ObservedAtUtc
                        ELSE [LastStatusChangeAtUtc]
                    END,

                [UpdatedAtUtc] =
                    CASE
                        WHEN @NowUtc <
                            COALESCE([UpdatedAtUtc], [CreatedAtUtc])
                        THEN COALESCE([UpdatedAtUtc], [CreatedAtUtc])
                        ELSE @NowUtc
                    END

            WHERE [Id] = @Id;

            SET @Applied = 1;

            SET @CurrentAdministrativeStatus =
                @AdministrativeStatus;

            SET @CurrentOperationalStatus =
                @OperationalStatus;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            @Applied AS [Applied],
            @Created AS [Created],
            @StateChanged AS [StateChanged],
            @PreviousAdministrativeStatus AS [PreviousAdministrativeStatus],
            @CurrentAdministrativeStatus AS [CurrentAdministrativeStatus],
            @PreviousOperationalStatus AS [PreviousOperationalStatus],
            @CurrentOperationalStatus AS [CurrentOperationalStatus];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO