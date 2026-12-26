CREATE PROCEDURE [discovery].[DiscoveryRule_Update]
    @Id BIGINT,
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

    DECLARE @CurrentStatus INT;
    DECLARE @CurrentProxyId BIGINT;
    DECLARE @CurrentIpRange NVARCHAR(2048);
    DECLARE @Changed BIT = 0;
    DECLARE @ScopeChanged BIT = 0;
    DECLARE @OwnTransaction BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT
            @CurrentStatus = [Status],
            @CurrentProxyId = [ProxyId],
            @CurrentIpRange = [IpRange]

        FROM [discovery].[DiscoveryRules]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @Id;

        IF @CurrentStatus IS NULL
            THROW 57011, 'Discovery rule does not exist.', 1;

        IF @CurrentStatus = 1
            THROW 57012, 'Discovery rule is currently running.', 1;

        IF @ProxyId IS NOT NULL
            AND NOT EXISTS
            (
                SELECT 1
                FROM [distributed].[Proxies] WITH (HOLDLOCK)
                WHERE [Id] = @ProxyId
            )
            THROW 51008, 'Proxy does not exist.', 1;

        IF EXISTS
        (
            SELECT
                @CurrentProxyId,
                CONVERT(VARBINARY(MAX), @CurrentIpRange)

            EXCEPT

            SELECT
                @ProxyId,
                CONVERT(VARBINARY(MAX), @IpRange)
        )
            SET @ScopeChanged = 1;

        IF @ScopeChanged = 1
            AND EXISTS
            (
                SELECT 1
                FROM [discovery].[DiscoveredHosts]
                    WITH (UPDLOCK, HOLDLOCK)
                WHERE [DiscoveryRuleId] = @Id
            )
            THROW 57013, 'Discovery scope cannot be changed while discovered hosts exist.', 1;

        UPDATE R
        SET
            [Name] = @Name,
            [Description] = @Description,
            [IpRange] = @IpRange,
            [ProxyId] = @ProxyId,
            [IntervalSeconds] = @IntervalSeconds,
            [MaxConcurrency] = @MaxConcurrency,
            [UpdatedAtUtc] = SYSUTCDATETIME()

        FROM [discovery].[DiscoveryRules] AS R

        WHERE
            R.[Id] = @Id
            AND EXISTS
            (
                SELECT
                    CONVERT(VARBINARY(MAX), R.[Name]),
                    CONVERT(VARBINARY(MAX), R.[Description]),
                    CONVERT(VARBINARY(MAX), R.[IpRange]),
                    R.[ProxyId],
                    R.[IntervalSeconds],
                    R.[MaxConcurrency]

                EXCEPT

                SELECT
                    CONVERT(VARBINARY(MAX), @Name),
                    CONVERT(VARBINARY(MAX), @Description),
                    CONVERT(VARBINARY(MAX), @IpRange),
                    @ProxyId,
                    @IntervalSeconds,
                    @MaxConcurrency
            );

        IF @@ROWCOUNT > 0
            SET @Changed = 1;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            @Changed AS [Changed],
            @ScopeChanged AS [ScopeChanged];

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