CREATE PROCEDURE [distributed].[AgentRegistration_Update]
    @Id BIGINT,
    @CredentialId BIGINT = NULL,
    @HeartbeatIntervalSeconds INT = 30
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @HeartbeatIntervalSeconds IS NULL
        OR @HeartbeatIntervalSeconds <= 0
        THROW 56006, 'Invalid heartbeat interval.', 1;

    DECLARE @CurrentVersion BIGINT;
    DECLARE @CurrentCredentialId BIGINT;
    DECLARE @CurrentHeartbeatInterval INT;

    DECLARE @CredentialChanged BIT = 0;
    DECLARE @ConfigurationChanged BIT = 0;
    DECLARE @OwnTransaction BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT
            @CurrentVersion = [ConfigurationVersion],
            @CurrentCredentialId = [CredentialId],
            @CurrentHeartbeatInterval =
                [HeartbeatIntervalSeconds]

        FROM [distributed].[AgentRegistrations]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @Id;

        IF @CurrentVersion IS NULL
            THROW 56025, 'Agent registration does not exist.', 1;

        IF @CredentialId IS NOT NULL
            AND NOT EXISTS
            (
                SELECT 1
                FROM [security].[Credentials] WITH (HOLDLOCK)
                WHERE
                    [Id] = @CredentialId
                    AND [IsEnabled] = 1
                    AND [CredentialType] IN (7, 8)
            )
            THROW 56008, 'Invalid or unavailable distributed node credential.', 1;

        IF EXISTS
        (
            SELECT @CurrentCredentialId
            EXCEPT
            SELECT @CredentialId
        )
            SET @CredentialChanged = 1;

        IF @CredentialChanged = 1
            OR @CurrentHeartbeatInterval
                <> @HeartbeatIntervalSeconds
            SET @ConfigurationChanged = 1;

        IF @ConfigurationChanged = 1
            AND @CurrentVersion = 9223372036854775807
            THROW 56015, 'Configuration version limit reached.', 1;

        IF @ConfigurationChanged = 1
        BEGIN

            UPDATE [distributed].[AgentRegistrations]
            SET
                [CredentialId] = @CredentialId,

                [HeartbeatIntervalSeconds] =
                    @HeartbeatIntervalSeconds,

                [ConfigurationVersion] =
                    @CurrentVersion + 1,

                [AppliedConfigurationVersion] =
                    CASE
                        WHEN @CredentialChanged = 1 THEN NULL
                        ELSE [AppliedConfigurationVersion]
                    END,

                [LastConfigurationSyncAtUtc] =
                    CASE
                        WHEN @CredentialChanged = 1 THEN NULL
                        ELSE [LastConfigurationSyncAtUtc]
                    END,

                [Status] =
                    CASE
                        WHEN @CredentialChanged = 1 THEN 0
                        ELSE [Status]
                    END,

                [UpdatedAtUtc] = SYSUTCDATETIME()

            WHERE [Id] = @Id;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],

            @CurrentVersion + @ConfigurationChanged
                AS [ConfigurationVersion],

            @ConfigurationChanged AS [ConfigurationChanged],
            @CredentialChanged AS [CredentialChanged];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1
            AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO