CREATE PROCEDURE [discovery].[DiscoveryRule_Create]
    @Name NVARCHAR(128),
    @IpRange NVARCHAR(2048),
    @Description NVARCHAR(1024) = NULL,
    @ProxyId BIGINT = NULL,
    @IntervalSeconds INT = 1800,
    @MaxConcurrency INT = 16
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');
    SET @IpRange = NULLIF(TRIM(@IpRange), N'');
    SET @Description = NULLIF(TRIM(@Description), N'');

    IF @Name IS NULL
        THROW 57001, 'Discovery rule name is required.', 1;

    IF @IpRange IS NULL
        THROW 57002, 'IP range is required.', 1;

    IF @IntervalSeconds IS NULL OR @IntervalSeconds <= 0
        THROW 57003, 'Invalid discovery interval.', 1;

    IF @MaxConcurrency IS NULL
        OR @MaxConcurrency NOT BETWEEN 1 AND 256
        THROW 57004, 'Maximum concurrency must be between 1 and 256.', 1;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @Id BIGINT;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        IF @ProxyId IS NOT NULL
            AND NOT EXISTS
            (
                SELECT 1
                FROM [distributed].[Proxies] WITH (HOLDLOCK)
                WHERE [Id] = @ProxyId
            )
            THROW 51008, 'Proxy does not exist.', 1;

        INSERT INTO [discovery].[DiscoveryRules]
        (
            [ProxyId],
            [Name],
            [Description],
            [IpRange],
            [IntervalSeconds],
            [MaxConcurrency],
            [IsEnabled]
        )
        VALUES
        (
            @ProxyId,
            @Name,
            @Description,
            @IpRange,
            @IntervalSeconds,
            @MaxConcurrency,
            0
        );

        SET @Id = CONVERT(BIGINT, SCOPE_IDENTITY());

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT @Id AS [Id];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1
            AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 57005, 'Discovery rule name already exists.', 1;

        THROW;

    END CATCH;
END;
GO