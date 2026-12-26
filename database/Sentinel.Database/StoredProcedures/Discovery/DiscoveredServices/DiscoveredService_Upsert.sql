CREATE PROCEDURE [discovery].[DiscoveredService_Upsert]
    @DiscoveryRuleId BIGINT,
    @DiscoveredHostId BIGINT,
    @DiscoveryCheckId BIGINT,
    @ExecutionStartedAtUtc DATETIME2(7),
    @ObservedAtUtc DATETIME2(7),
    @Status INT,
    @SourceProxyId BIGINT = NULL,
    @ServiceName NVARCHAR(128) = NULL,
    @ServiceValue NVARCHAR(2048) = NULL,
    @Error NVARCHAR(2048) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @ServiceName = NULLIF(TRIM(@ServiceName), N'');
    SET @Error = NULLIF(TRIM(@Error), N'');

    IF @Status IS NULL OR @Status NOT IN (0, 1, 2)
        THROW 57048, 'Invalid discovered service status.', 1;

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
    DECLARE @CheckIsEnabled BIT;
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

        --------------------------------------------------------
        -- Validate discovery execution.
        --------------------------------------------------------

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

        --------------------------------------------------------
        -- Validate discovered host.
        --------------------------------------------------------

        IF NOT EXISTS
        (
            SELECT 1

            FROM [discovery].[DiscoveredHosts]
                WITH (UPDLOCK, HOLDLOCK)

            WHERE
                [Id] = @DiscoveredHostId
                AND [DiscoveryRuleId] = @DiscoveryRuleId
        )
            THROW 57042, 'Discovered host does not exist.', 1;

        --------------------------------------------------------
        -- Validate discovery check.
        --------------------------------------------------------

        SELECT @CheckIsEnabled = [IsEnabled]

        FROM [discovery].[DiscoveryChecks]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE
            [Id] = @DiscoveryCheckId
            AND [DiscoveryRuleId] = @DiscoveryRuleId;

        IF @CheckIsEnabled IS NULL
            THROW 57049, 'Discovery check does not belong to the rule or does not exist.', 1;

        IF @CheckIsEnabled = 0
            THROW 57050, 'Discovery check is disabled.', 1;

        --------------------------------------------------------
        -- Retrieve current service state.
        --------------------------------------------------------

        SELECT
            @Id = [Id],
            @PreviousStatus = [Status],
            @LastCheckedAtUtc = [LastCheckedAtUtc]

        FROM [discovery].[DiscoveredServices]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE
            [DiscoveredHostId] = @DiscoveredHostId
            AND [DiscoveryCheckId] = @DiscoveryCheckId;

        SET @CurrentStatus = @PreviousStatus;

        --------------------------------------------------------
        -- First successful observation.
        --------------------------------------------------------

        IF @Id IS NULL AND @Status = 1
        BEGIN

            INSERT INTO [discovery].[DiscoveredServices]
            (
                [DiscoveryRuleId],
                [DiscoveredHostId],
                [DiscoveryCheckId],
                [ServiceName],
                [ServiceValue],
                [Status],
                [ConsecutiveFailures],
                [FirstSeenAtUtc],
                [LastSeenAtUtc],
                [LastCheckedAtUtc],
                [LastStatusChangeAtUtc],
                [LastError]
            )
            VALUES
            (
                @DiscoveryRuleId,
                @DiscoveredHostId,
                @DiscoveryCheckId,
                @ServiceName,
                @ServiceValue,
                1,
                0,
                @ObservedAtUtc,
                @ObservedAtUtc,
                @ObservedAtUtc,
                @ObservedAtUtc,
                NULL
            );

            SET @Id = CONVERT(BIGINT, SCOPE_IDENTITY());

            SET @Applied = 1;
            SET @Created = 1;
            SET @CurrentStatus = 1;

        END

        --------------------------------------------------------
        -- Update existing service.
        --------------------------------------------------------

        ELSE IF @Id IS NOT NULL
            AND @ObservedAtUtc > @LastCheckedAtUtc
        BEGIN

            UPDATE [discovery].[DiscoveredServices]

            SET
                [ServiceName] =
                    CASE WHEN @Status = 1
                        THEN COALESCE(
                            @ServiceName,
                            [ServiceName]
                        )
                        ELSE [ServiceName]
                    END,

                [ServiceValue] =
                    CASE WHEN @Status = 1
                        THEN COALESCE(
                            @ServiceValue,
                            [ServiceValue]
                        )
                        ELSE [ServiceValue]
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
                    END,

                [LastError] =
                    CASE WHEN @Status = 1
                        THEN NULL
                        ELSE @Error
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