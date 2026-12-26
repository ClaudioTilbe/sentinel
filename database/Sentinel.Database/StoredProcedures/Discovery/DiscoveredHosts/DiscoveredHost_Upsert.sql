CREATE PROCEDURE [discovery].[DiscoveredHost_Upsert]
    @DiscoveryRuleId BIGINT,
    @ExecutionStartedAtUtc DATETIME2(7),
    @IpAddress NVARCHAR(45),
    @ObservedAtUtc DATETIME2(7),
    @Status INT,
    @SourceProxyId BIGINT = NULL,
    @DnsName NVARCHAR(255) = NULL,
    @MacAddress NVARCHAR(17) = NULL,
    @SystemName NVARCHAR(255) = NULL,
    @SystemDescription NVARCHAR(2048) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @IpAddress = NULLIF(TRIM(@IpAddress), N'');
    SET @DnsName = NULLIF(TRIM(@DnsName), N'');
    SET @MacAddress = NULLIF(TRIM(@MacAddress), N'');
    SET @SystemName = NULLIF(TRIM(@SystemName), N'');
    SET @SystemDescription =
        NULLIF(TRIM(@SystemDescription), N'');

    IF @IpAddress IS NULL
        THROW 57036, 'IP address is required.', 1;

    IF @Status IS NULL OR @Status NOT IN (0, 1, 2)
        THROW 57037, 'Invalid discovery host status.', 1;

    IF @ExecutionStartedAtUtc IS NULL
        THROW 57017, 'Execution start timestamp is required.', 1;

    IF @ObservedAtUtc IS NULL
        OR @ObservedAtUtc < @ExecutionStartedAtUtc
        OR @ObservedAtUtc > SYSUTCDATETIME()
        THROW 57038, 'Invalid observation timestamp.', 1;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @Id BIGINT;
    DECLARE @RuleStatus INT;
    DECLARE @RuleProxyId BIGINT;
    DECLARE @CurrentExecutionStartedAtUtc DATETIME2(7);
    DECLARE @LastCheckedAtUtc DATETIME2(7);

    DECLARE @Applied BIT = 0;
    DECLARE @Created BIT = 0;
    DECLARE @StateChanged BIT = 0;
    DECLARE @PreviousStatus INT;
    DECLARE @CurrentStatus INT;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT
            @RuleStatus = [Status],
            @RuleProxyId = [ProxyId],
            @CurrentExecutionStartedAtUtc =
                [LastExecutionStartedAtUtc]

        FROM [discovery].[DiscoveryRules]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @DiscoveryRuleId;

        IF @RuleStatus IS NULL
            THROW 57011, 'Discovery rule does not exist.', 1;

        IF @RuleStatus <> 1
            OR @CurrentExecutionStartedAtUtc IS NULL
            OR @CurrentExecutionStartedAtUtc <>
                @ExecutionStartedAtUtc
            THROW 57039, 'Discovery execution is no longer valid.', 1;

        IF EXISTS
        (
            SELECT @RuleProxyId
            EXCEPT
            SELECT @SourceProxyId
        )
            THROW 57040, 'Invalid discovery execution source.', 1;

        SELECT
            @Id = [Id],
            @PreviousStatus = [Status],
            @LastCheckedAtUtc = [LastCheckedAtUtc]

        FROM [discovery].[DiscoveredHosts]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE
            [DiscoveryRuleId] = @DiscoveryRuleId
            AND [IpAddress] = @IpAddress;

        SET @CurrentStatus = @PreviousStatus;

        --------------------------------------------------------
        -- First successful observation.
        --------------------------------------------------------

        IF @Id IS NULL AND @Status = 1
        BEGIN

            INSERT INTO [discovery].[DiscoveredHosts]
            (
                [DiscoveryRuleId],
                [IpAddress],
                [DnsName],
                [MacAddress],
                [SystemName],
                [SystemDescription],
                [Status],
                [ConsecutiveFailures],
                [FirstSeenAtUtc],
                [LastSeenAtUtc],
                [LastCheckedAtUtc],
                [LastStatusChangeAtUtc]
            )
            VALUES
            (
                @DiscoveryRuleId,
                @IpAddress,
                @DnsName,
                @MacAddress,
                @SystemName,
                @SystemDescription,
                1,
                0,
                @ObservedAtUtc,
                @ObservedAtUtc,
                @ObservedAtUtc,
                @ObservedAtUtc
            );

            SET @Id = CONVERT(BIGINT, SCOPE_IDENTITY());

            SET @Applied = 1;
            SET @Created = 1;
            SET @CurrentStatus = 1;

        END

        --------------------------------------------------------
        -- Update an existing discovered host.
        --------------------------------------------------------

        ELSE IF @Id IS NOT NULL
            AND @ObservedAtUtc > @LastCheckedAtUtc
        BEGIN

            UPDATE [discovery].[DiscoveredHosts]

            SET
                [DnsName] =
                    CASE WHEN @Status = 1
                        THEN COALESCE(@DnsName, [DnsName])
                        ELSE [DnsName]
                    END,

                [MacAddress] =
                    CASE WHEN @Status = 1
                        THEN COALESCE(@MacAddress, [MacAddress])
                        ELSE [MacAddress]
                    END,

                [SystemName] =
                    CASE WHEN @Status = 1
                        THEN COALESCE(@SystemName, [SystemName])
                        ELSE [SystemName]
                    END,

                [SystemDescription] =
                    CASE WHEN @Status = 1
                        THEN COALESCE(
                            @SystemDescription,
                            [SystemDescription]
                        )
                        ELSE [SystemDescription]
                    END,

                [Status] = @Status,

                [ConsecutiveFailures] =
                    CASE
                        WHEN @Status = 1 THEN 0

                        WHEN @Status = 2
                            AND [ConsecutiveFailures] < 2147483647
                            THEN [ConsecutiveFailures] + 1

                        ELSE [ConsecutiveFailures]
                    END,

                [LastSeenAtUtc] =
                    CASE WHEN @Status = 1
                        THEN @ObservedAtUtc
                        ELSE [LastSeenAtUtc]
                    END,

                [LastCheckedAtUtc] = @ObservedAtUtc,

                [LastStatusChangeAtUtc] =
                    CASE WHEN [Status] <> @Status
                        THEN @ObservedAtUtc
                        ELSE [LastStatusChangeAtUtc]
                    END

            WHERE [Id] = @Id;

            SET @Applied = 1;
            SET @CurrentStatus = @Status;

            IF @PreviousStatus <> @Status
                SET @StateChanged = 1;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            @Applied AS [Applied],
            @Created AS [Created],
            @StateChanged AS [StateChanged],
            @PreviousStatus AS [PreviousStatus],
            @CurrentStatus AS [CurrentStatus];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO