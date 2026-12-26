CREATE PROCEDURE [notifications].[Alert_Create]
    @MonitoringEventId BIGINT,
    @ActionId BIGINT,
    @ActionOperationId BIGINT,
    @Destination NVARCHAR(512),
    @Message NVARCHAR(MAX),
    @Subject NVARCHAR(512) = NULL,
    @UserMediaId BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @Id BIGINT;
    DECLARE @Created BIT = 0;

    DECLARE @ActionIsEnabled BIT;
    DECLARE @ActionEventType INT;
    DECLARE @EventType INT;
    DECLARE @Severity INT;

    DECLARE @MediaTypeId BIGINT;
    DECLARE @UserId BIGINT;
    DECLARE @ConfiguredDestination NVARCHAR(512);
    DECLARE @DelaySeconds INT;
    DECLARE @OperationIsEnabled BIT;

    DECLARE @MaxAttempts INT;
    DECLARE @RetryIntervalSeconds INT;
    DECLARE @MediaTypeIsEnabled BIT;
    DECLARE @CredentialId BIGINT;

    DECLARE @NowUtc DATETIME2(7);

    SET @Destination = TRIM(@Destination);

    IF @Destination IS NULL OR LEN(@Destination) = 0
        THROW 58048, 'Alert destination is required.', 1;

    IF @Message IS NULL OR LEN(TRIM(@Message)) = 0
        THROW 58049, 'Alert message is required.', 1;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        --------------------------------------------------------
        -- Lock parent action.
        --------------------------------------------------------

        SELECT
            @ActionIsEnabled = [IsEnabled],
            @ActionEventType = [EventType]

        FROM [notifications].[Actions]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @ActionId;

        IF @ActionIsEnabled IS NULL
            THROW 58024, 'Action does not exist.', 1;

        --------------------------------------------------------
        -- Validate operation ownership.
        --------------------------------------------------------

        SELECT
            @MediaTypeId = [MediaTypeId],
            @UserId = [UserId],
            @ConfiguredDestination = [Destination],
            @DelaySeconds = [DelaySeconds],
            @OperationIsEnabled = [IsEnabled]

        FROM [notifications].[ActionOperations]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE
            [Id] = @ActionOperationId
            AND [ActionId] = @ActionId;

        IF @MediaTypeId IS NULL
            THROW 58045, 'Action operation does not exist.', 1;

        --------------------------------------------------------
        -- Check idempotency before validating current state.
        --------------------------------------------------------

        SELECT @Id = [Id]

        FROM [notifications].[Alerts]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE
            [MonitoringEventId] = @MonitoringEventId
            AND [ActionOperationId] = @ActionOperationId
            AND [Destination] = @Destination;

        IF @Id IS NOT NULL
        BEGIN
            IF @OwnTransaction = 1
                COMMIT TRANSACTION;

            SELECT
                @Id AS [Id],
                CAST(0 AS BIT) AS [Created];

            RETURN;
        END;

        --------------------------------------------------------
        -- Validate enabled configuration.
        --------------------------------------------------------

        IF @ActionIsEnabled = 0
            OR @OperationIsEnabled = 0
            THROW 58050, 'Action or operation is disabled.', 1;

        --------------------------------------------------------
        -- Retrieve event and historical problem severity.
        --------------------------------------------------------

        SELECT
            @EventType = E.[Type],
            @Severity = P.[Severity]

        FROM [events].[MonitoringEvents] AS E
            WITH (HOLDLOCK)

        LEFT JOIN [events].[Problems] AS P
            WITH (HOLDLOCK)
            ON
            (
                E.[Type] = 1
                AND P.[OpeningEventId] = E.[Id]
            )
            OR
            (
                E.[Type] = 2
                AND P.[RecoveryEventId] = E.[Id]
            )

        WHERE E.[Id] = @MonitoringEventId;

        IF @EventType IS NULL
            THROW 58051, 'Monitoring event does not exist.', 1;

        IF @EventType <> @ActionEventType
            THROW 58052, 'Event type does not match action.', 1;

        IF @Severity IS NULL
            THROW 58053, 'Event severity could not be resolved.', 1;

        --------------------------------------------------------
        -- Validate media type.
        --------------------------------------------------------

        SELECT
            @MediaTypeIsEnabled = [IsEnabled],
            @CredentialId = [CredentialId],
            @MaxAttempts = [MaxAttempts],
            @RetryIntervalSeconds = [RetryIntervalSeconds]

        FROM [notifications].[MediaTypes]
            WITH (HOLDLOCK)

        WHERE [Id] = @MediaTypeId;

        IF ISNULL(@MediaTypeIsEnabled, 0) = 0
            THROW 58054, 'Alert media type is disabled or unavailable.', 1;

        IF @CredentialId IS NOT NULL
            AND NOT EXISTS
            (
                SELECT 1

                FROM [security].[Credentials] WITH (HOLDLOCK)

                WHERE
                    [Id] = @CredentialId
                    AND [IsEnabled] = 1
            )
            THROW 58055, 'Alert credential is unavailable.', 1;

        --------------------------------------------------------
        -- Validate direct destination.
        --------------------------------------------------------

        IF @UserId IS NULL
        BEGIN

            IF @UserMediaId IS NOT NULL
                OR @ConfiguredDestination IS NULL
                OR CONVERT(VARBINARY(MAX), @ConfiguredDestination)
                    <> CONVERT(VARBINARY(MAX), @Destination)
                THROW 58056, 'Alert destination does not match operation.', 1;

        END
        ELSE
        BEGIN

            ----------------------------------------------------
            -- Validate user-based destination.
            ----------------------------------------------------

            IF NOT EXISTS
            (
                SELECT 1

                FROM [security].[Users] WITH (HOLDLOCK)

                WHERE
                    [Id] = @UserId
                    AND [IsEnabled] = 1
            )
                THROW 58057, 'Alert recipient user is unavailable.', 1;

            IF NOT EXISTS
            (
                SELECT 1

                FROM [notifications].[UserMedia] WITH (HOLDLOCK)

                WHERE
                    [Id] = @UserMediaId
                    AND [UserId] = @UserId
                    AND [MediaTypeId] = @MediaTypeId
                    AND [IsEnabled] = 1
                    AND [MinimumSeverity] <= @Severity

                    AND CONVERT(VARBINARY(MAX), [Destination])
                        = CONVERT(VARBINARY(MAX), @Destination)
            )
                THROW 58058, 'Alert user media is unavailable or invalid.', 1;

        END;

        --------------------------------------------------------
        -- Create persistent alert.
        --------------------------------------------------------

        SET @NowUtc = SYSUTCDATETIME();

        INSERT INTO [notifications].[Alerts]
        (
            [MonitoringEventId],
            [ActionOperationId],
            [MediaTypeId],
            [UserId],
            [Destination],
            [Subject],
            [Message],
            [Status],
            [AttemptCount],
            [MaxAttempts],
            [RetryIntervalSeconds],
            [CreatedAtUtc],
            [ScheduledAtUtc]
        )
        VALUES
        (
            @MonitoringEventId,
            @ActionOperationId,
            @MediaTypeId,
            @UserId,
            @Destination,
            @Subject,
            @Message,
            0,
            0,
            @MaxAttempts,
            @RetryIntervalSeconds,
            @NowUtc,
            DATEADD(SECOND, @DelaySeconds, @NowUtc)
        );

        SET @Id = CONVERT(BIGINT, SCOPE_IDENTITY());
        SET @Created = 1;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            @Created AS [Created];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO